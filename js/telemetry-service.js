/**
 * @file telemetry-service.js
 * @project TalkToYou - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description captura local de erros, buffer circular system_logs e exportação de relatório de diagnóstico
 * @motivation Produto técnico-científico do Mestrado (UFMG): observabilidade Offline-First/Local-First para suporte a famílias e terapeutas, sem registrar dados pessoais (LGPD).
 */
(function () {
    "use strict";

    /** @type {number} Limite circular do histórico local de erros. */
    const MAX_LOGS = 30;

    /** @type {string} Chave de fallback no localStorage quando IndexedDB falha. */
    const STORAGE_LOGS_KEY = "talktoyou_system_logs";

    /** @type {string} Chave de métricas agregadas (boot/seed). */
    const STORAGE_METRICS_KEY = "talktoyou_telemetry_metrics";

    /** @type {Set<string>} Metadados técnicos permitidos (sem PII terapêutico). */
    const ALLOWED_META_KEYS = new Set([
        "itemId",
        "parentId",
        "error",
        "code",
        "message",
        "name",
        "stack",
        "filename",
        "lineno",
        "colno",
        "durationMs",
        "count",
        "status",
        "reason",
        "source",
        "type",
        "online"
    ]);

    /**
     * @typedef {object} TelemetryMetrics
     * @property {number|null} bootMs
     * @property {number|null} dbSeedMs
     * @property {number|null} loadBoardMs
     * @property {number|null} itemsCount
     * @property {string|null} lastUpdatedAt
     */

    /** @type {TelemetryMetrics} */
    let metrics = {
        bootMs: null,
        dbSeedMs: null,
        loadBoardMs: null,
        itemsCount: null,
        lastUpdatedAt: null
    };

    /** @type {number|null} */
    let bootStartedAt = null;

    /** @type {Array<object>} */
    let memoryLogs = [];

    /** @type {boolean} */
    let initialized = false;

    /** @type {string} Cache do status de microfone (não solicita permissão automaticamente). */
    let microphonePermissionLabel = "Não Testado";

    /**
     * @description Lê JSON do localStorage sem lançar exceção.
     * @param {string} key - Chave de armazenamento.
     * @param {*} fallback - Valor padrão.
     * @returns {*}
     */
    function safeReadJson(key, fallback) {
        try {
            const raw = localStorage.getItem(key);
            if (!raw) {
                return fallback;
            }
            return JSON.parse(raw);
        } catch (_error) {
            return fallback;
        }
    }

    /**
     * @description Grava JSON no localStorage sem lançar exceção.
     * @param {string} key - Chave de armazenamento.
     * @param {*} value - Valor serializável.
     * @returns {void}
     */
    function safeWriteJson(key, value) {
        try {
            localStorage.setItem(key, JSON.stringify(value));
        } catch (_error) {
            // Cota/storage bloqueado: telemetria nunca deve quebrar o app.
        }
    }

    /**
     * @description Mascara PII em texto livre: sequências numéricas longas
     * (telefones) e caminhos absolutos do sistema de arquivos.
     * @param {string} text - Texto bruto.
     * @returns {string} Texto redigido.
     */
    function scrubSensitiveText(text) {
        return String(text == null ? "" : text)
            .replace(/[A-Za-z]:\\[^\s"']+/g, "[path]")
            .replace(/\/(?:Users|home|data|var|tmp|storage|android|private)\/[^\s"']+/g, "[path]")
            .replace(/\+?\d[\d\s().-]{7,}\d/g, "[number]");
    }

    /**
     * @description Remove campos sensíveis e limita tamanho das strings.
     * @param {object|null|undefined} meta - Metadados brutos.
     * @returns {object}
     */
    function sanitizeMeta(meta) {
        if (!meta || typeof meta !== "object") {
            return {};
        }

        const safe = {};

        Object.keys(meta).forEach((key) => {
            if (!ALLOWED_META_KEYS.has(key)) {
                return;
            }

            let value = meta[key];

            if (value == null) {
                return;
            }

            if (typeof value === "number" || typeof value === "boolean") {
                safe[key] = value;
                return;
            }

            if (typeof value === "string") {
                const trimmed = scrubSensitiveText(value.trim()).slice(0, 500);
                if (trimmed) {
                    safe[key] = trimmed;
                }
                return;
            }

            try {
                safe[key] = scrubSensitiveText(String(value)).slice(0, 500);
            } catch (_error) {
                // ignora valor não serializável
            }
        });

        return safe;
    }

    /**
     * @description Normaliza origem do erro para o relatório.
     * @param {string} category - Categoria interna.
     * @param {string} [explicitSource] - Origem explícita.
     * @returns {string} UI | Promise | Dexie | Audio | SW | Boot | Learning | Telemetry
     */
    function normalizeSource(category, explicitSource) {
        if (explicitSource) {
            return String(explicitSource);
        }

        const map = {
            runtime: "UI",
            promise: "Promise",
            database: "Dexie",
            dexie: "Dexie",
            audio: "Audio",
            tts: "Audio",
            sw: "SW",
            serviceworker: "SW",
            boot: "Boot",
            learning: "Learning",
            board: "UI",
            telemetry: "Telemetry"
        };

        return map[String(category || "").toLowerCase()] || "UI";
    }

    /**
     * @description Persiste buffer circular em localStorage.
     * @returns {void}
     */
    function persistLogsLocal() {
        if (memoryLogs.length > MAX_LOGS) {
            memoryLogs = memoryLogs.slice(memoryLogs.length - MAX_LOGS);
        }
        safeWriteJson(STORAGE_LOGS_KEY, memoryLogs);
    }

    /**
     * @description Persiste métricas agregadas.
     * @returns {void}
     */
    function persistMetrics() {
        metrics.lastUpdatedAt = new Date().toISOString();
        safeWriteJson(STORAGE_METRICS_KEY, metrics);
    }

    /**
     * @description Retorna a tabela Dexie de logs (`system_logs` ou legado `logs`).
     * @returns {object|null}
     */
    function getDexieLogTable() {
        try {
            if (typeof window.db === "undefined") {
                return null;
            }
            if (window.db.system_logs) {
                return window.db.system_logs;
            }
            if (window.db.logs) {
                return window.db.logs;
            }
        } catch (_error) {
            return null;
        }
        return null;
    }

    /**
     * @description Tenta gravar também no IndexedDB (best-effort).
     * @param {object} entry - Registro já sanitizado.
     * @returns {Promise<void>}
     */
    async function persistToDexie(entry) {
        try {
            const table = getDexieLogTable();
            if (!table) {
                return;
            }

            await table.add({
                level: entry.level,
                category: entry.category,
                source: entry.source,
                event: entry.event,
                message: entry.message,
                stack: entry.stack,
                meta: entry.meta,
                createdAt: entry.createdAt
            });

            const count = await table.count();
            if (count > MAX_LOGS) {
                const overflow = count - MAX_LOGS;
                const oldest = await table.orderBy("id").limit(overflow).primaryKeys();
                if (oldest && oldest.length) {
                    await table.bulkDelete(oldest);
                }
            }
        } catch (_error) {
            // Falha no Dexie não interrompe o app; localStorage já é a base.
        }
    }

    /**
     * @description Registra um evento técnico local (error-only preferencialmente).
     * @param {"info"|"warn"|"error"|"metric"} level - Severidade.
     * @param {string} category - Categoria técnica.
     * @param {string} event - Código curto do evento.
     * @param {object} [meta] - Metadados técnicos permitidos.
     * @returns {void}
     */
    function log(level, category, event, meta) {
        try {
            const safeMeta = sanitizeMeta(meta);
            const source = normalizeSource(category, safeMeta.source);
            const message =
                (safeMeta.error && String(safeMeta.error)) ||
                (safeMeta.message && String(safeMeta.message)) ||
                String(event || "unknown");
            const stack = safeMeta.stack ? String(safeMeta.stack).slice(0, 800) : "";

            const entry = {
                id: Date.now() + Math.floor(Math.random() * 1000),
                level: String(level || "info"),
                category: String(category || "general").slice(0, 40),
                source: source,
                event: String(event || "unknown").slice(0, 80),
                message: message.slice(0, 500),
                stack: stack,
                meta: safeMeta,
                createdAt: new Date().toISOString()
            };

            /*
                Buffer prioriza erros/avisos. Eventos info/metric de ciclo de vida
                não entram no histórico exportado, exceto limpeza/telemetria crítica.
            */
            const shouldStore =
                entry.level === "error" ||
                entry.level === "warn" ||
                entry.event === "LOGS_CLEARED";

            if (shouldStore) {
                memoryLogs.push(entry);
                persistLogsLocal();
                persistToDexie(entry);
            }
        } catch (_error) {
            // Logger nunca quebra o app.
        }
    }

    /**
     * @description API explícita para serviços (Dexie/Audio/Learning) reportarem falhas.
     * @param {string} source - Origem: UI | Promise | Dexie | Audio | SW | Learning.
     * @param {Error|string|object} error - Erro capturado.
     * @param {object} [context] - Contexto técnico adicional.
     * @returns {void}
     */
    function captureError(source, error, context) {
        try {
            let message = "unknown_error";
            let stack = "";

            if (typeof error === "string") {
                message = error;
            } else if (error && typeof error === "object") {
                message = error.message ? String(error.message) : String(error);
                stack = error.stack ? String(error.stack) : "";
            }

            const categoryMap = {
                UI: "runtime",
                Promise: "promise",
                Dexie: "dexie",
                Audio: "audio",
                SW: "sw",
                Learning: "learning",
                Boot: "boot"
            };

            log("error", categoryMap[source] || "runtime", "CAPTURED_ERROR", Object.assign(
                {
                    source: source || "UI",
                    error: message.slice(0, 500),
                    message: message.slice(0, 500),
                    stack: stack
                        .split("\n")
                        .slice(0, 8)
                        .join("\n")
                        .slice(0, 800)
                },
                sanitizeMeta(context)
            ));
        } catch (_error) {
            // ignore
        }
    }

    /**
     * @description Marca o início do boot (performance.now).
     * @returns {void}
     */
    function markBootStart() {
        try {
            bootStartedAt =
                typeof performance !== "undefined" && performance.now
                    ? performance.now()
                    : Date.now();
        } catch (_error) {
            bootStartedAt = Date.now();
        }
    }

    /**
     * @description Finaliza medição de boot.
     * @returns {number|null} Duração em ms.
     */
    function markBootEnd() {
        try {
            if (bootStartedAt == null) {
                return null;
            }

            const now =
                typeof performance !== "undefined" && performance.now
                    ? performance.now()
                    : Date.now();
            const durationMs = Math.max(0, Math.round(now - bootStartedAt));
            metrics.bootMs = durationMs;
            persistMetrics();
            return durationMs;
        } catch (_error) {
            return null;
        }
    }

    /**
     * @description Registra tempo de carga/seed do banco.
     * @param {number} durationMs - Duração em milissegundos.
     * @returns {void}
     */
    function markDbSeed(durationMs) {
        try {
            metrics.dbSeedMs = Math.max(0, Math.round(Number(durationMs) || 0));
            persistMetrics();
        } catch (_error) {
            // ignore
        }
    }

    /**
     * @description Registra tempo de renderização do loadBoard.
     * @param {number} durationMs - Duração em milissegundos.
     * @param {number} [parentId] - Pasta renderizada.
     * @returns {void}
     */
    function markLoadBoard(durationMs, parentId) {
        try {
            metrics.loadBoardMs = Math.max(0, Math.round(Number(durationMs) || 0));
            persistMetrics();
        } catch (_error) {
            // ignore
        }
    }

    /**
     * @description Atualiza contagem estimada de itens no banco.
     * @param {number} count - Quantidade de itens.
     * @returns {void}
     */
    function setItemsCount(count) {
        try {
            metrics.itemsCount = Math.max(0, Math.round(Number(count) || 0));
            persistMetrics();
        } catch (_error) {
            // ignore
        }
    }

    /**
     * @description Detecta modo de exibição (Standalone / Browser / WebView).
     * @returns {string}
     */
    function detectDisplayMode() {
        try {
            const ua = navigator.userAgent || "";
            const standalone =
                window.matchMedia("(display-mode: standalone)").matches ||
                window.navigator.standalone === true;

            if (/wv|WebView/i.test(ua)) {
                return "WebView";
            }

            if (standalone) {
                return "Standalone";
            }

            return "Browser";
        } catch (_error) {
            return "Browser";
        }
    }

    /**
     * @description Detecta plataforma aproximada (legado + relatório).
     * @returns {string}
     */
    function detectPlatform() {
        try {
            if (navigator.userAgentData && navigator.userAgentData.platform) {
                return String(navigator.userAgentData.platform);
            }
            return String(navigator.platform || "Desconhecida");
        } catch (_error) {
            return "Desconhecida";
        }
    }

    /**
     * @description Lê versões do app/seed/schema.
     * @returns {{ appVersion: string, seedVersion: string, dbSchemaVersion: string|number }}
     */
    function getVersionInfo() {
        const payload = window.TalkToYouVersion || {};
        return {
            appVersion: payload.APP_VERSION || "1.0.0",
            seedVersion: payload.SEED_VERSION || "—",
            dbSchemaVersion: payload.DB_SCHEMA_VERSION || 1
        };
    }

    /**
     * @description Idioma ativo do aplicativo (i18n).
     * @returns {string}
     */
    function getActiveLanguage() {
        try {
            if (
                window.TalkToYouI18n &&
                typeof TalkToYouI18n.getCurrentLanguage === "function"
            ) {
                return TalkToYouI18n.getCurrentLanguage();
            }
        } catch (_error) {
            // ignore
        }

        try {
            return localStorage.getItem("talktoyou_language") || "pt-BR";
        } catch (_error) {
            return "pt-BR";
        }
    }

    /**
     * @description Status do IndexedDB/Dexie.
     * @returns {string}
     */
    function getIndexedDbStatus() {
        try {
            if (!window.indexedDB) {
                return "Indisponível";
            }
            if (typeof window.db !== "undefined" && window.db) {
                return "Disponível";
            }
            return "Disponível";
        } catch (_error) {
            return "Indisponível";
        }
    }

    /**
     * @description Status do Service Worker.
     * @returns {Promise<string>}
     */
    async function getServiceWorkerStatus() {
        try {
            if (!("serviceWorker" in navigator)) {
                return "Não Suportado";
            }

            const registration = await navigator.serviceWorker.getRegistration();
            if (registration && (registration.active || navigator.serviceWorker.controller)) {
                return "Ativo";
            }
            return "Inativo";
        } catch (_error) {
            return "Não Suportado";
        }
    }

    /**
     * @description Status da Web Speech Synthesis.
     * @returns {string}
     */
    function getSpeechStatus() {
        try {
            return "speechSynthesis" in window ? "Suportado" : "Não Suportado";
        } catch (_error) {
            return "Não Suportado";
        }
    }

    /**
     * @description Consulta permissão de microfone sem forçar prompt (quando possível).
     * @returns {Promise<string>}
     */
    async function refreshMicrophonePermissionLabel() {
        try {
            if (!navigator.permissions || typeof navigator.permissions.query !== "function") {
                microphonePermissionLabel = "Não Testado";
                return microphonePermissionLabel;
            }

            const result = await navigator.permissions.query({ name: "microphone" });
            if (result.state === "granted") {
                microphonePermissionLabel = "Permitido";
            } else if (result.state === "denied") {
                microphonePermissionLabel = "Negado";
            } else {
                microphonePermissionLabel = "Não Testado";
            }
        } catch (_error) {
            microphonePermissionLabel = "Não Testado";
        }

        return microphonePermissionLabel;
    }

    /**
     * @description Snapshot técnico do ambiente web/PWA.
     * @returns {Promise<object>}
     */
    async function getEnvironmentSnapshot() {
        const versions = getVersionInfo();
        await refreshMicrophonePermissionLabel();

        return {
            reportDate: new Date(),
            appVersion: versions.appVersion,
            seedVersion: versions.seedVersion,
            dbSchemaVersion: versions.dbSchemaVersion,
            userAgent: String(navigator.userAgent || "").slice(0, 240),
            platform: detectPlatform(),
            screenWidth: window.screen ? window.screen.width : window.innerWidth,
            screenHeight: window.screen ? window.screen.height : window.innerHeight,
            devicePixelRatio: window.devicePixelRatio || 1,
            deviceMemory:
                typeof navigator.deviceMemory === "number"
                    ? navigator.deviceMemory
                    : null,
            displayMode: detectDisplayMode(),
            systemLanguage: navigator.language || "—",
            appLanguage: getActiveLanguage(),
            indexedDbStatus: getIndexedDbStatus(),
            serviceWorkerStatus: await getServiceWorkerStatus(),
            speechStatus: getSpeechStatus(),
            microphoneStatus: microphonePermissionLabel,
            online: typeof navigator.onLine === "boolean" ? navigator.onLine : true
        };
    }

    /**
     * @description Retorna métricas em memória.
     * @returns {TelemetryMetrics}
     */
    function getMetrics() {
        return Object.assign({}, metrics);
    }

    /**
     * @description Retorna logs recentes (mais novos primeiro).
     * @param {number} [limit=50] - Quantidade máxima.
     * @returns {Array<object>}
     */
    function getRecentLogs(limit) {
        const max = Math.max(1, Number(limit) || 50);
        return memoryLogs.slice().reverse().slice(0, max);
    }

    /**
     * @description Filtra erros/avisos recentes.
     * @param {number} [limit=30] - Quantidade.
     * @returns {Array<object>}
     */
    function getRecentErrors(limit) {
        const max = Math.max(1, Number(limit) || 30);
        return memoryLogs
            .slice()
            .reverse()
            .filter((entry) => entry.level === "error" || entry.level === "warn")
            .slice(0, max);
    }

    /**
     * @description Formata data/hora local.
     * @param {Date|string} value - Data.
     * @param {boolean} [withSeconds=true] - Inclui segundos.
     * @returns {string}
     */
    function formatDateTime(value, withSeconds) {
        try {
            const date = value instanceof Date ? value : new Date(value);
            if (Number.isNaN(date.getTime())) {
                return "—";
            }

            const dd = String(date.getDate()).padStart(2, "0");
            const mm = String(date.getMonth() + 1).padStart(2, "0");
            const yyyy = date.getFullYear();
            const hh = String(date.getHours()).padStart(2, "0");
            const min = String(date.getMinutes()).padStart(2, "0");
            const ss = String(date.getSeconds()).padStart(2, "0");

            if (withSeconds === false) {
                return `${dd}/${mm}/${yyyy} ${hh}:${min}`;
            }

            return `${dd}/${mm}/${yyyy} ${hh}:${min}:${ss}`;
        } catch (_error) {
            return "—";
        }
    }

    /**
     * @description Atualiza contagem de itens via Dexie (best-effort).
     * @returns {Promise<void>}
     */
    async function refreshItemsCount() {
        try {
            if (typeof window.db !== "undefined" && window.db.items) {
                const count = await window.db.items.count();
                setItemsCount(count);
            }
        } catch (error) {
            captureError("Dexie", error, { event: "COUNT_ITEMS_FAILED" });
        }
    }

    /**
     * @description Monta o texto completo do relatório de diagnóstico.
     * @returns {Promise<string>}
     */
    async function buildReportText() {
        await refreshItemsCount();
        const env = await getEnvironmentSnapshot();
        const errors = getRecentErrors(MAX_LOGS);
        const perf = getMetrics();
        const fmtMs = (value) =>
            value == null || Number.isNaN(Number(value)) ? "—" : `${Math.round(Number(value))} ms`;
        const memoryLabel =
            env.deviceMemory != null ? `${env.deviceMemory} GB` : "N/A";

        const lines = [
            "==================================================",
            "🤖 DIAGNÓSTICO DO DISPOSITIVO & SISTEMA (TalkToYou)",
            "==================================================",
            `• App: TalkToYou (Versão: ${env.appVersion} · Seed: ${env.seedVersion})`,
            `• Navegador/UserAgent: ${env.userAgent}`,
            `• Plataforma: ${env.platform}`,
            `• Tela: ${env.screenWidth}x${env.screenHeight} (DPI: ${env.devicePixelRatio})`,
            `• Memória Estimada (RAM): ${memoryLabel}`,
            `• Modo PWA / Display: ${env.displayMode}`,
            `• Idioma do Sistema: ${env.systemLanguage} (App i18n: ${env.appLanguage})`,
            "",
            "--- Status do Armazenamento & APIs ---",
            `• IndexedDB (Dexie): ${env.indexedDbStatus}`,
            `• Service Worker: ${env.serviceWorkerStatus}`,
            `• Web Speech Synthesis (TTS): ${env.speechStatus}`,
            `• Web Audio API / Microfone: ${env.microphoneStatus}`,
            "==================================================",
            "",
            `Total de Erros Registrados: ${errors.length}`,
            `Relatório Gerado em: ${env.reportDate.toISOString()} (${formatDateTime(env.reportDate)})`,
            `Modo de Buffer: errorOnly · Poda automática: máx. ${MAX_LOGS} eventos`,
            `DB Schema: v${env.dbSchemaVersion} | Rede: ${env.online ? "Online" : "Offline"}`,
            "",
            "--- Desempenho (última medição local) ---",
            `• Boot: ${fmtMs(perf.bootMs)}`,
            `• Seed/Banco: ${fmtMs(perf.dbSeedMs)}`,
            `• Renderização da prancha (loadBoard): ${fmtMs(perf.loadBoardMs)}`,
            `• Itens no banco: ${perf.itemsCount == null ? "—" : perf.itemsCount}`,
            "",
            "==================================================",
            "📜 HISTÓRICO DE ERROS REGISTRADOS",
            "=================================================="
        ];

        if (errors.length === 0) {
            lines.push("Nenhum erro registrado recentemente.");
        } else {
            errors.forEach((entry) => {
                lines.push("--------------------------------------------------");
                lines.push(
                    `[${formatDateTime(entry.createdAt)}] | Origem: ${entry.source || normalizeSource(entry.category)}`
                );
                lines.push(
                    `Mensagem: ${scrubSensitiveText(entry.message || entry.event || "sem detalhe")}`
                );
                const stack =
                    entry.stack ||
                    (entry.meta && entry.meta.stack ? entry.meta.stack : "");
                lines.push(
                    `Stack Trace / Detalhes: ${stack && String(stack).trim() ? scrubSensitiveText(String(stack).trim()) : "—"}`
                );
                lines.push("--------------------------------------------------");
            });
        }

        lines.push("");
        lines.push(
            "ℹ️ Relatório local-first. Não inclui rótulos de cards, contatos ou mídias pessoais."
        );
        lines.push(
            "ℹ️ Se precisar de suporte, envie este arquivo para a equipe de desenvolvimento."
        );

        return lines.join("\n");
    }

    /**
     * @description HTML resumido opcional para o topo do modal.
     * @returns {Promise<string>}
     */
    async function buildReportSummaryHtml() {
        const env = await getEnvironmentSnapshot();
        const errors = getRecentErrors(MAX_LOGS);

        return `
            <div class="telemetry-summary">
                <p><strong>App:</strong> TalkToYou v${escapeHtml(String(env.appVersion))} · Seed ${escapeHtml(String(env.seedVersion))}</p>
                <p><strong>Display:</strong> ${escapeHtml(env.displayMode)} |
                   <strong>TTS:</strong> ${escapeHtml(env.speechStatus)} |
                   <strong>Dexie:</strong> ${escapeHtml(env.indexedDbStatus)}</p>
                <p><strong>Erros no buffer:</strong> ${errors.length} / ${MAX_LOGS}</p>
            </div>
        `;
    }

    /**
     * @description Escapa HTML para inserção segura.
     * @param {string} text - Texto.
     * @returns {string}
     */
    function escapeHtml(text) {
        return String(text || "")
            .replace(/&/g, "&amp;")
            .replace(/</g, "&lt;")
            .replace(/>/g, "&gt;")
            .replace(/"/g, "&quot;")
            .replace(/'/g, "&#39;");
    }

    /**
     * @description Limpa histórico de logs (localStorage + Dexie).
     * @returns {Promise<void>}
     */
    async function clearLogs() {
        memoryLogs = [];
        persistLogsLocal();

        try {
            const table = getDexieLogTable();
            if (table) {
                await table.clear();
            }
        } catch (_error) {
            // ignore
        }
    }

    /**
     * @description Copia o relatório para a área de transferência.
     * @returns {Promise<boolean>}
     */
    async function copyReport() {
        const text = await buildReportText();

        try {
            if (navigator.clipboard && window.isSecureContext) {
                await navigator.clipboard.writeText(text);
                return true;
            }
        } catch (_error) {
            // fallback abaixo
        }

        try {
            const textarea = document.createElement("textarea");
            textarea.value = text;
            textarea.setAttribute("readonly", "");
            textarea.style.position = "fixed";
            textarea.style.left = "-9999px";
            document.body.appendChild(textarea);
            textarea.select();
            const ok = document.execCommand("copy");
            document.body.removeChild(textarea);
            return Boolean(ok);
        } catch (_error) {
            captureError("UI", _error, { event: "REPORT_COPY_FAILED" });
            return false;
        }
    }

    /**
     * @description Compartilha via Web Share API ou faz fallback para copiar.
     * @returns {Promise<"shared"|"copied"|"failed">}
     */
    async function shareReport() {
        const text = await buildReportText();

        try {
            if (navigator.share && typeof navigator.share === "function") {
                await navigator.share({
                    title: "Diagnostico-TalkToYou.txt",
                    text: text
                });
                return "shared";
            }
        } catch (error) {
            if (error && error.name === "AbortError") {
                return "failed";
            }
        }

        const copied = await copyReport();
        return copied ? "copied" : "failed";
    }

    /**
     * @description Exporta o relatório como arquivo .txt (download Blob).
     * @returns {Promise<string>} Nome do arquivo gerado.
     */
    async function exportTxt() {
        const text = await buildReportText();
        const stamp = new Date();
        const fileName =
            "diagnostico_talktoyou_" +
            stamp.getFullYear() +
            String(stamp.getMonth() + 1).padStart(2, "0") +
            String(stamp.getDate()).padStart(2, "0") +
            "_" +
            String(stamp.getHours()).padStart(2, "0") +
            String(stamp.getMinutes()).padStart(2, "0") +
            String(stamp.getSeconds()).padStart(2, "0") +
            ".txt";

        const blob = new Blob([text], { type: "text/plain;charset=utf-8" });
        const url = URL.createObjectURL(blob);
        const anchor = document.createElement("a");
        anchor.href = url;
        anchor.download = fileName;
        anchor.rel = "noopener";
        document.body.appendChild(anchor);
        anchor.click();
        document.body.removeChild(anchor);
        setTimeout(() => URL.revokeObjectURL(url), 1500);

        return fileName;
    }

    /**
     * @description Intercepta erros globais de runtime e promises.
     * @returns {void}
     */
    function installGlobalErrorHandlers() {
        window.addEventListener("error", (event) => {
            try {
                const stack =
                    event && event.error && event.error.stack
                        ? String(event.error.stack)
                            .split("\n")
                            .slice(0, 8)
                            .join("\n")
                        : "";

                log("error", "runtime", "WINDOW_ONERROR", {
                    source: "UI",
                    message: event && event.message ? String(event.message) : "unknown",
                    filename:
                        event && event.filename
                            ? String(event.filename).slice(-120)
                            : undefined,
                    lineno: event && event.lineno,
                    colno: event && event.colno,
                    error:
                        event && event.error && event.error.message
                            ? String(event.error.message)
                            : event && event.message
                              ? String(event.message)
                              : "unknown",
                    stack: stack
                });
            } catch (_error) {
                // ignore
            }
        });

        window.addEventListener("unhandledrejection", (event) => {
            try {
                const reason = event && event.reason;
                let message = "unhandledrejection";
                let stack = "";

                if (reason) {
                    if (typeof reason === "string") {
                        message = reason;
                    } else if (reason.message) {
                        message = String(reason.message);
                        stack = reason.stack
                            ? String(reason.stack).split("\n").slice(0, 8).join("\n")
                            : "";
                    } else {
                        message = String(reason);
                    }
                }

                log("error", "promise", "UNHANDLED_REJECTION", {
                    source: "Promise",
                    message: message.slice(0, 500),
                    error: message.slice(0, 500),
                    stack: stack
                });
            } catch (_error) {
                // ignore
            }
        });
    }

    /**
     * @description Inicializa o serviço (idempotente e fail-safe).
     * @returns {void}
     */
    function init() {
        if (initialized) {
            return;
        }

        initialized = true;

        try {
            const legacy = safeReadJson("talktoyou_telemetry_logs", []);
            const current = safeReadJson(STORAGE_LOGS_KEY, []);
            memoryLogs = Array.isArray(current) && current.length
                ? current
                : Array.isArray(legacy)
                  ? legacy
                  : [];

            if (memoryLogs.length > MAX_LOGS) {
                memoryLogs = memoryLogs.slice(memoryLogs.length - MAX_LOGS);
                persistLogsLocal();
            }

            const storedMetrics = safeReadJson(STORAGE_METRICS_KEY, null);
            if (storedMetrics && typeof storedMetrics === "object") {
                metrics = Object.assign({}, metrics, storedMetrics);
            }

            installGlobalErrorHandlers();
            markBootStart();
            refreshMicrophonePermissionLabel();
        } catch (_error) {
            // ignore
        }
    }

    // Inicialização imediata para capturar erros desde o carregamento do script.
    init();

    /**
     * @description API pública do módulo de telemetria/diagnóstico.
     * @type {object}
     */
    window.TalkToYouTelemetry = {
        init: init,
        log: log,
        captureError: captureError,
        markBootStart: markBootStart,
        markBootEnd: markBootEnd,
        markDbSeed: markDbSeed,
        markLoadBoard: markLoadBoard,
        setItemsCount: setItemsCount,
        refreshItemsCount: refreshItemsCount,
        getMetrics: getMetrics,
        getRecentLogs: getRecentLogs,
        getRecentErrors: getRecentErrors,
        getEnvironmentSnapshot: getEnvironmentSnapshot,
        buildReportText: buildReportText,
        buildReportSummaryHtml: buildReportSummaryHtml,
        clearLogs: clearLogs,
        copyReport: copyReport,
        shareReport: shareReport,
        exportTxt: exportTxt,
        detectPlatform: detectPlatform,
        MAX_LOGS: MAX_LOGS
    };
})();
