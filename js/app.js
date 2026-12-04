/**
 * @file app.js
 * @project TalkToYou - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description controlador central da interface, navegação, CRUD, backup, internacionalização, módulo Aprender e eventos do PWA
 * @motivation Desenvolvido como produto técnico/científico para o projeto de Mestrado, motivado pela necessidade de fornecer uma solução de CAA 100% local-first, gratuita, personalizável e acessível para famílias, terapeutas e usuários com severas restrições na fala, garantindo total privacidade dos dados através de armazenamento estritamente local (IndexedDB/Dexie).
 */

/*
======================================================================
Fluxo de bootstrap (por quê este arquivo é o orquestrador):

  version → telemetry → dexie → audio/pdf/i18n/learning → feature-help → app

1) Preferências locais (idioma, grid, debounce, learning_module_enabled)
2) Dexie pronto + seed oficial (sem apagar personalização)
3) loadBoard(0) renderiza a raiz
4) Card virtual Aprender só se o toggle estiver ligado

Este módulo concentra UI de propósito: o PWA não usa framework de rotas.
Refatorar em vários arquivos exige plano separado (risco alto de regressão CAA).
Diagramas: docs/arquitetura_fluxos.md
======================================================================
*/

/* ----------------------------------------------------------------------
   1. ESTADO GLOBAL DA INTERFACE

   Estes estados são mantidos em memória enquanto o app está aberto.
   Os dados permanentes ficam no IndexedDB, configurado em dexie-setup.js.
---------------------------------------------------------------------- */
let currentParentId = 0;
let pathHistory = [];
/** @type {boolean} Usuário está em qualquer tela do módulo Aprender. */
let isLearningScreen = false;

/** @type {boolean} Evita cliques paralelos no tabuleiro Aprender durante validação/áudio. */
let learningBoardClickBusy = false;
let currentImageBase64 = null;
let synth = window.speechSynthesis;
let voices = [];
let isBusy = false;

/**
 * @description Sanitiza telefone para discagem `tel:` (dígitos e `+` inicial opcional).
 * @param {*} raw - Valor bruto do cadastro, backup ou card.
 * @returns {string|null} Número sanitizado ou null se vazio/sem dígitos.
 */
function sanitizePhoneNumber(raw) {
    if (raw == null) return null;
    const trimmed = String(raw).trim();
    if (!trimmed) return null;
    const hasPlusPrefix = trimmed.startsWith("+");
    const digits = trimmed.replace(/[^0-9]/g, "");
    if (!digits) return null;
    return hasPlusPrefix ? `+${digits}` : digits;
}

/**
 * @description Indica card de telefone/emergência (tipos atuais e legado `phone`).
 * @param {object} item - Item da prancha.
 * @returns {boolean}
 */
function isEmergencyPhoneItem(item) {
    return Boolean(item && (item.type === "emergency-phone" || item.type === "phone"));
}

/**
 * @description Exibe aviso visual temporário (toast) sem bloquear a prancha.
 * @param {string} message - Texto já localizado.
 * @returns {void}
 */
function showAppToast(message) {
    let toast = document.getElementById("app-toast");
    if (!toast) {
        toast = document.createElement("div");
        toast.id = "app-toast";
        toast.className = "app-toast";
        toast.setAttribute("role", "status");
        toast.setAttribute("aria-live", "polite");
        document.body.appendChild(toast);
    }
    toast.textContent = message;
    toast.classList.add("is-visible");
    if (toast._talkToYouTimer) {
        clearTimeout(toast._talkToYouTimer);
    }
    toast._talkToYouTimer = setTimeout(() => {
        toast.classList.remove("is-visible");
    }, 4500);
}

/**
 * @description Atualiza a barra de frase visível (role=status) com a frase composta.
 * @param {string} phrase - Frase exibida (rótulos na ordem falada).
 * @param {boolean} [speaking=false] - Indica fala em andamento.
 * @returns {void}
 */
function updateSentenceBar(phrase, speaking = false) {
    const bar = document.getElementById("sentence-bar");
    const text = document.getElementById("sentence-bar-text");
    if (!bar || !text) return;
    const value = String(phrase || "").trim();
    text.textContent = value || getText("board.phraseHint");
    bar.classList.toggle("is-speaking", Boolean(speaking && value));
}

/**
 * @description Monta a frase visível a partir da sequência (pasta só entra se composeMode).
 * @param {Array<object>} sequence - Sequência de fala do clique.
 * @returns {string}
 */
function buildSentenceBarPhrase(sequence) {
    if (!Array.isArray(sequence)) return "";
    return sequence
        .filter((item) => item && (item.type !== "folder" || item.composeMode === true))
        .map((item) => getDisplayLabel(item))
        .join(" ")
        .trim();
}
let lastFocusedElement = null;

/** @type {HTMLElement|null} Modal com focus trap ativo. */
let activeModalForFocusTrap = null;

/** @type {((event: KeyboardEvent) => void)|null} Ouvinte de Tab para armadilha de foco. */
let modalFocusTrapListener = null;

/** @description Chave PIX institucional do projeto TalkToYou. @type {string} */
const TALKTOYOU_PIX_KEY = "260675cd-dd42-4c90-9154-9b684c386dcd";

/*
   Idioma usado no momento da edição de um card.

   Essa informação é necessária porque agora os cards oficiais podem ter
   nomes personalizados por idioma. Assim, editar um card em inglês altera
   somente o texto em inglês, sem afetar português ou espanhol.
*/
let currentEditLanguage = "pt-BR";
let currentEditOriginalLabelValue = "";

/* ----------------------------------------------------------------------
   CONTROLE DE VERSÃO DA APLICAÇÃO

   Estas constantes vêm de js/version.js.

   Elas permitem separar:
   - versão geral do aplicativo;
   - versão do cache offline;
   - versão dos cards oficiais de pré-carga;
   - versão da estrutura do banco local.

   Isso é importante para evolução acadêmica do projeto, porque permite
   atualizar o sistema sem apagar ou sobrescrever a personalização terapêutica
   criada pelo usuário.
---------------------------------------------------------------------- */
const VERSION_INFO = window.TalkToYouVersion || {
    APP_VERSION: "1.2.0",
    CACHE_VERSION: "1",
    SEED_VERSION: "1.0.1",
    DB_SCHEMA_VERSION: 4
};

const APP_RUNTIME_VERSION = VERSION_INFO.APP_VERSION;
const APP_SEED_VERSION = VERSION_INFO.SEED_VERSION;
const APP_DB_SCHEMA_VERSION = VERSION_INFO.DB_SCHEMA_VERSION;

const APP_VERSION_STORAGE_KEY = "talktoyou_app_version";
const DB_SCHEMA_STORAGE_KEY = "talktoyou_db_schema_version";
const SELECTED_LEARNING_FOLDER_KEY = "selected_learning_folder";

/*
   Mantém compatibilidade com chamadas externas antigas.
   Mesmo removendo onclick do HTML, algumas funções continuam globais.
*/
window.processImage = processImage;

/* ----------------------------------------------------------------------
   2. INICIALIZAÇÃO DA APLICAÇÃO
---------------------------------------------------------------------- */

/**
 * @description Registra o listener que inicia o TalkToYou após o DOM estar pronto.
 * @returns {void}
 * @throws {Error} Não propaga; falhas são tratadas em initializeApplication.
 */
document.addEventListener("DOMContentLoaded", initializeApplication);

/**
 * @description Inicializa a aplicação quando o HTML já foi carregado (eventos, i18n, seed, prancha).
 * @returns {Promise<void>}
 * @throws {Error} Não propaga; exibe alert com messages.startupError e registra no console.
 */
async function initializeApplication() {
    try {
        if (window.TalkToYouTelemetry) {
            TalkToYouTelemetry.init();
        }

        bindInterfaceEvents();
        loadWorkspaceProfile();
        configureAndroidBackButton();
        configureItemTypeBehavior();
        initializeInternationalization();

        populateVoiceList();

        if (speechSynthesis.onvoiceschanged !== undefined) {
            speechSynthesis.onvoiceschanged = populateVoiceList;
        }

        applyInterfaceLanguage();

        /*
    Verifica e registra a versão atual do aplicativo.

    Esta etapa não apaga dados personalizados.
    Ela apenas prepara o app para saber qual versão está em execução.
*/
registerApplicationVersion();

/*
    Sincroniza os cards oficiais do sistema.

    A função seedInitialData(), agora controlada pelo dexie-setup.js,
    não serve mais apenas para primeira instalação. Ela também atualiza
    cards oficiais quando a SEED_VERSION muda.

    Importante:
    Cards personalizados do usuário não são apagados nem traduzidos.
*/
        const seedStartedAt = (typeof performance !== "undefined" && performance.now)
            ? performance.now()
            : Date.now();

        await seedInitialData();

        if (window.TalkToYouTelemetry) {
            const seedEndedAt = (typeof performance !== "undefined" && performance.now)
                ? performance.now()
                : Date.now();
            TalkToYouTelemetry.markDbSeed(seedEndedAt - seedStartedAt);
            await TalkToYouTelemetry.refreshItemsCount();
        }

        /*
            Inicializa o módulo Aprender de forma isolada.
            O módulo recebe apenas funções seguras de leitura.
            Ele NÃO altera cards, NÃO altera banco e NÃO interfere
            na renderização principal do TalkToYou.
        */
        if (window.TalkToYouLearning) {
            TalkToYouLearning.init({
                getFolder: (folderId) => fetchFolderForLearning(folderId),
                getChildCards: (folderId) => fetchChildCardsForLearning(folderId),
                getDistractorCards: (folderId, excludeIds, limit) =>
                    fetchDistractorCardsForLearning(folderId, excludeIds, limit),
                playSequence: (items) => playLearningSequence(items),
                getLanguage: () => {
                    if (typeof getSpeechLanguage === "function") {
                        return getSpeechLanguage();
                    }

                    return currentEditLanguage || "pt-BR";
                },
                getText: (key) => getText(key)
            });
        }

        loadGridPreference();
        loadDebouncePreference();
        loadVoiceRatePitchPreferences();

        await loadBoard(0);

        if (window.TalkToYouTelemetry) {
            TalkToYouTelemetry.markBootEnd();
        }
    } catch (error) {
        console.error("Erro crítico na inicialização do TalkToYou:", error);

        if (window.TalkToYouTelemetry) {
            TalkToYouTelemetry.log("error", "boot", "STARTUP_ERROR", {
                error: error && error.message ? String(error.message) : String(error)
            });
            TalkToYouTelemetry.markBootEnd();
        }

        alert(
            getText("messages.startupError") + "\n\n" +
            (error && error.message ? error.message : error)
        );
    } finally {
        hideSplashScreen(1000);
    }
}

/**
 * @description Oculta a tela de abertura (splash) com fade-out após atraso configurável.
 * @param {number} [delayMs=1000] - Milissegundos antes de iniciar o fade.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function hideSplashScreen(delayMs = 1000) {
    setTimeout(() => {
        const splash = document.getElementById("splash-screen");

        if (!splash) return;

        splash.style.opacity = "0";

        setTimeout(() => {
            splash.remove();
        }, 500);
    }, delayMs);
}

/**
 * @description Integra o botão voltar do Android/navegador com modais, menu e navegação da prancha.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function configureAndroidBackButton() {
    window.history.replaceState({ talkToYouRoot: true }, "");
    window.history.pushState({ talkToYouApp: true }, "");

    window.onpopstate = async () => {
        const hasOpenModal = closeTopLayerIfNeeded();

        if (hasOpenModal) {
            window.history.pushState({ talkToYouApp: true }, "");
            return;
        }

        if (currentParentId !== 0 || pathHistory.length > 0) {
            await navigateBack();
            window.history.pushState({ talkToYouApp: true }, "");
        }
    };
}

/**
 * @description Fecha menu lateral ou modal aberto antes da navegação (botão voltar do sistema).
 * @returns {boolean} true se fechou menu ou modal e a navegação deve ser adiada.
 * @throws {Error} Não propaga exceções.
 */
function closeTopLayerIfNeeded() {
    const menu = document.getElementById("side-menu");
    const menuOverlay = document.getElementById("menu-overlay");

    if (menu && menu.classList.contains("open")) {
        menu.classList.remove("open");

        if (menuOverlay) {
            menuOverlay.style.display = "none";
        }

        return true;
    }

    if (getOpenModalElement()) {
        closeModals();
        return true;
    }

    return false;
}

/**
 * @description Exibe ou oculta grupos do formulário conforme o tipo pasta/card/emergency-phone.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function updateItemTypeFormVisibility() {
    const itemType = getValue("item-type") || "card";

    setDisplay("compose-mode-group", itemType === "folder" ? "block" : "none");
    setDisplay("phone-mode-group", itemType === "emergency-phone" ? "block" : "none");
    setDisplay("alarm-mode-group", itemType === "card" ? "block" : "none");
}

/**
 * @description Vincula mudança do tipo de item à visibilidade dos campos do formulário CRUD.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function configureItemTypeBehavior() {
    const itemType = document.getElementById("item-type");

    if (!itemType) return;

    itemType.addEventListener("change", updateItemTypeFormVisibility);
}

/**
 * @description Aplica textos da interface via TalkToYouI18n ou fallback getText.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function applyInterfaceLanguage() {
    /*
        Se o arquivo js/i18n.js estiver carregado, ele assume a tradução
        dos elementos marcados com data-i18n no HTML.
    */
    if (window.TalkToYouI18n) {
        TalkToYouI18n.applyTranslations();
        updateLanguageLinks();
        renderWorkspaceProfileUI();
        renderContextTabs();
        return;
    }

    /*
        Fallback de segurança para versões sem i18n.js.
    */
    const uiTitle = document.getElementById("ui-title");
    const appWindowTitle = document.getElementById("app-window-title");

    if (uiTitle) {
        uiTitle.innerText = getText("app.title");
    }

    if (appWindowTitle) {
        appWindowTitle.innerText = getText("app.windowTitle");
    }
}

/* ----------------------------------------------------------------------
   3. EVENTOS DA INTERFACE

   O HTML revisado usa IDs nos elementos.
   Os eventos são vinculados aqui, evitando onclick inline.
---------------------------------------------------------------------- */

/**
 * @description Vincula cliques, inputs e atalhos da interface principal e do módulo Aprender.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function bindInterfaceEvents() {
    bindClick("btn-stop-alarm", stopAlarm);
    bindClick("header-back", navigateBack);
    bindClick("btn-open-menu", toggleMenu);
    bindClick("menu-overlay", toggleMenu);

    bindClick("btn-add-item", () => openModal("add"));
    bindClick("btn-manage-items", () => openModal("manage"));

    bindClick("btn-export-backup", exportarPrancha);
    bindClick("btn-export-pdf", openPrintSelectionModal);
    bindClick("btn-print-confirm", confirmPrintSelection);
    document.querySelectorAll('input[name="print-scope"]').forEach((radio) => {
        radio.addEventListener("change", populatePrintPackOptions);
    });
    bindClick("btn-receive-collab", () => {
        const importInput = document.getElementById("input-import-backup");
        if (importInput) {
            importInput.click();
        }
    });
    bindClick("workspace-quick-export", openCollabExportModal);
    bindClick("workspace-new-item", openNewContextItemModal);
    bindClick("workspace-preload", generatePreloadTemplate);
    document.querySelectorAll(".profile-option").forEach((button) => {
        button.addEventListener("click", () => {
            setWorkspaceProfile(button.dataset.profile);
            const menu = document.getElementById("side-menu");
            if (menu && menu.classList.contains("open")) {
                toggleMenu();
            }
        });
    });
    bindClick("btn-export-collab", openCollabExportModal);
    bindClick("btn-collab-select-all", selectAllCollabExportItems);
    bindClick("btn-collab-clear-selection", clearCollabExportSelection);
    bindClick("btn-collab-export-confirm", exportCollabPack);
    bindClick("btn-collab-receive-confirm", () => resolveCollabReceiveModal(true));
    bindClick("btn-collab-receive-cancel", () => resolveCollabReceiveModal(false));
    document.querySelectorAll('input[name="collab-role"]').forEach((radio) => {
        radio.addEventListener("change", updateCollabRoleLabels);
    });

    const importBackupInput = document.getElementById("input-import-backup");
    if (importBackupInput) {
        importBackupInput.addEventListener("change", importarPrancha);
    }

    const itemImageInput = document.getElementById("item-image");
    if (itemImageInput) {
        itemImageInput.addEventListener("change", function() {
            processImage(this);
        });
    }

    bindClick("btn-open-donation-menu", openDonationModal);
    bindClick("btn-copy-pix-menu", (event) => copyPix(event));
    bindClick("btn-copy-pix-modal", (event) => copyPix(event));

    configureGlobalKeyboardAccessibility();

    bindClick("record-btn", toggleRecording);
    bindClick("btn-save-item", saveCRUDItem);
    bindClick("btn-delete", deleteItem);

    bindClick("btn-open-factory-reset", () => openModal("factory-reset"));
    bindClick("btn-confirm-factory-reset", restoreFactoryDefaults);

    bindClick("btn-open-diagnostics", () => openModal("diagnostics"));
    bindClick("btn-copy-diagnostics", copyDiagnosticsReport);
    bindClick("btn-share-diagnostics", shareDiagnosticsReport);
    bindClick("btn-export-diagnostics", exportDiagnosticsReport);
    bindClick("btn-clear-diagnostics", clearDiagnosticsLogs);

    document.querySelectorAll(".btn-close-modal").forEach((button) => {
        button.addEventListener("click", closeModals);
    });

    const gridConfig = document.getElementById("grid-config");
    if (gridConfig) {
        gridConfig.addEventListener("change", () => updateGridLayout(gridConfig.value));
    }

    bindClick("btn-open-language-picker", openLanguagePickerModal);
    bindClick("btn-open-grid-picker", openGridPickerModal);

    const voiceSelect = document.getElementById("voice-select");
    if (voiceSelect) {
        voiceSelect.addEventListener("change", saveVoicePreference);
    }

    ["voice-rate", "voice-pitch"].forEach((inputId) => {
        const input = document.getElementById(inputId);
        if (input) {
            input.addEventListener("input", saveVoiceRatePitchPreferences);
            input.addEventListener("change", saveVoiceRatePitchPreferences);
        }
    });
    bindClick("btn-learning-new-challenge", async () => {
        hideLearningFeedback();
        await renderLearningConfigScreen();
    });

    const debounceConfig = document.getElementById("debounce-config");
    if (debounceConfig) {
        debounceConfig.addEventListener("change", toggleDebounce);
    }

    /*
    ============================================================
    Módulo Aprender

    Toggle liga/desliga apenas (learning_module_enabled).
    Não redireciona ao jogo; o card aparece na prancha raiz.
    ============================================================
    */
    const learningToggle = document.getElementById("learning-toggle");

    if (learningToggle && window.TalkToYouLearning) {
        learningToggle.checked = TalkToYouLearning.isEnabled();
        learningToggle.setAttribute("aria-checked", String(learningToggle.checked));

        learningToggle.addEventListener("change", async () => {
            TalkToYouLearning.setEnabled(learningToggle.checked);
            learningToggle.setAttribute("aria-checked", String(learningToggle.checked));
            await loadBoard(currentParentId);
        });
    }
}

/**
 * @description Vincula listener de clique a um elemento por ID (ignora se ausente).
 * @param {string} elementId - ID do elemento no DOM.
 * @param {function(Event): void|Promise<void>} callback - Callback do clique.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function bindClick(elementId, callback) {
    const element = document.getElementById(elementId);

    if (!element || typeof callback !== "function") return;

    element.addEventListener("click", callback);
}

/* ----------------------------------------------------------------------
   4. VOZES, GRID E PROTEÇÃO CONTRA CLIQUES REPETIDOS
---------------------------------------------------------------------- */

/**
 * @description Preenche #voice-select com vozes TTS filtradas pelo idioma de fala atual.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function populateVoiceList() {
    const voiceSelect = document.getElementById("voice-select");

    if (!voiceSelect) return;

    const allVoices = synth.getVoices();
    const preferredLanguage = getSpeechLanguage().split("-")[0];

    voices = allVoices.filter((voice) =>
        voice.lang.toLowerCase().startsWith(preferredLanguage)
    );

    if (voices.length === 0) {
        voices = allVoices;
    }

    const selectedVoice = localStorage.getItem("talktoyou_voice") || "";

    voiceSelect.innerHTML = "";

    const defaultOption = document.createElement("option");
    defaultOption.value = "";
    defaultOption.textContent = getText("messages.defaultDeviceVoice");
    voiceSelect.appendChild(defaultOption);

    voices.forEach((voice) => {
        const option = document.createElement("option");

        option.value = voice.name;
        option.textContent = `${voice.name} (${voice.lang})`;
        option.setAttribute("data-name", voice.name);

        if (selectedVoice === voice.name) {
            option.selected = true;
        }

        voiceSelect.appendChild(option);
    });
}

/**
 * @description Persiste a voz TTS escolhida em localStorage e confirma por áudio.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function saveVoicePreference() {
    const select = document.getElementById("voice-select");

    if (!select) return;

    localStorage.setItem("talktoyou_voice", select.value || "");

    if (typeof speakText === "function") {
        speakText(getText("messages.voiceSelected"), () => {});
    }
}

/**
 * @description Lê taxa/tom salvos (0.5–2.0) e sincroniza os sliders de Configurações.
 * @returns {void}
 */
function loadVoiceRatePitchPreferences() {
    const rateInput = document.getElementById("voice-rate");
    const pitchInput = document.getElementById("voice-pitch");
    const rate = parseFloat(localStorage.getItem("talktoyou_rate") || "");
    const pitch = parseFloat(localStorage.getItem("talktoyou_pitch") || "");

    if (rateInput) {
        rateInput.value = String(Number.isFinite(rate) ? Math.min(2, Math.max(0.5, rate)) : 1.0);
    }
    if (pitchInput) {
        pitchInput.value = String(Number.isFinite(pitch) ? Math.min(2, Math.max(0.5, pitch)) : 1.1);
    }
    updateVoiceRatePitchOutputs();
}

/**
 * @description Atualiza os valores exibidos ao lado dos sliders de taxa/tom.
 * @returns {void}
 */
function updateVoiceRatePitchOutputs() {
    const rateInput = document.getElementById("voice-rate");
    const pitchInput = document.getElementById("voice-pitch");
    const rateOutput = document.getElementById("voice-rate-value");
    const pitchOutput = document.getElementById("voice-pitch-value");

    if (rateInput && rateOutput) {
        rateOutput.textContent = `${Number(rateInput.value).toFixed(1)}×`;
    }
    if (pitchInput && pitchOutput) {
        pitchOutput.textContent = `${Number(pitchInput.value).toFixed(1)}×`;
    }
}

/**
 * @description Persiste taxa/tom dos sliders nas chaves reservadas do PWA.
 * @returns {void}
 */
function saveVoiceRatePitchPreferences() {
    const rateInput = document.getElementById("voice-rate");
    const pitchInput = document.getElementById("voice-pitch");

    if (rateInput) {
        localStorage.setItem("talktoyou_rate", String(rateInput.value));
    }
    if (pitchInput) {
        localStorage.setItem("talktoyou_pitch", String(pitchInput.value));
    }
    updateVoiceRatePitchOutputs();
}

/**
 * @description Opções de tamanho da grade (valor → chave i18n).
 * @type {Array<{ value: string, i18nKey: string }>}
 */
const GRID_SIZE_OPTIONS = [
    { value: "auto", i18nKey: "grid.auto" },
    { value: "2", i18nKey: "grid.large" },
    { value: "3", i18nKey: "grid.medium" },
    { value: "4", i18nKey: "grid.small" },
    { value: "5", i18nKey: "grid.mini" }
];

/**
 * @description Atualiza CSS da grade e persiste preferência; sincroniza subtítulo do List Tile.
 * @param {string} value - auto | 2 | 3 | 4 | 5.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function updateGridLayout(value) {
    const board = document.getElementById("board-grid");

    if (!board) return;

    if (value === "auto") {
        document.documentElement.style.setProperty("--grid-cols", "auto-fill");
        document.documentElement.style.setProperty("--card-min-width", "140px");
        board.classList.remove("is-fixed-grid");
    } else {
        document.documentElement.style.setProperty("--grid-cols", value);
        board.classList.add("is-fixed-grid");
    }

    localStorage.setItem("talktoyou_grid_pref", value);
    updateGridPreferenceSubtitle(value);
}

/**
 * @description Rótulo i18n do tamanho de card atual.
 * @param {string} [value] - Preferência; se omitida, lê localStorage.
 * @returns {string}
 * @throws {Error} Não propaga exceções.
 */
function getGridPreferenceLabel(value) {
    const preference = value || localStorage.getItem("talktoyou_grid_pref") || "auto";
    const option = GRID_SIZE_OPTIONS.find((item) => item.value === preference);
    return getText(option ? option.i18nKey : "grid.auto");
}

/**
 * @description Atualiza o subtítulo do List Tile de tamanho dos cards.
 * @param {string} [value] - Preferência atual.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function updateGridPreferenceSubtitle(value) {
    const label = document.getElementById("grid-current-label");
    if (label) {
        label.textContent = getGridPreferenceLabel(value);
    }
}

/**
 * @description Restaura preferência de tamanho dos cards do localStorage ao iniciar.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function loadGridPreference() {
    const preference = localStorage.getItem("talktoyou_grid_pref") || "auto";
    const select = document.getElementById("grid-config");

    if (select) {
        select.value = preference;
    }

    updateGridLayout(preference);
}

/**
 * @description Abre o modal centralizado de seleção de idioma.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function openLanguagePickerModal() {
    lastFocusedElement = document.activeElement;

    const menu = document.getElementById("side-menu");
    if (menu && menu.classList.contains("open")) {
        toggleMenu();
    }

    document.querySelectorAll(".modal").forEach((modal) => {
        modal.style.display = "none";
    });
    detachModalFocusTrap();

    renderLanguagePickerOptions();
    showModal("language-picker-modal");
}

/**
 * @description Abre o modal centralizado de tamanho dos cards.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function openGridPickerModal() {
    lastFocusedElement = document.activeElement;

    const menu = document.getElementById("side-menu");
    if (menu && menu.classList.contains("open")) {
        toggleMenu();
    }

    document.querySelectorAll(".modal").forEach((modal) => {
        modal.style.display = "none";
    });
    detachModalFocusTrap();

    renderGridPickerOptions();
    showModal("grid-picker-modal");
}

/**
 * @description Monta botões de idioma no modal (pt / en / es) com estado selecionado.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function renderLanguagePickerOptions() {
    const container = document.getElementById("language-picker-options");
    if (!container || !window.TalkToYouI18n) return;

    const current = TalkToYouI18n.getCurrentLanguage();
    container.innerHTML = "";

    Object.values(TalkToYouI18n.SUPPORTED_LANGUAGES).forEach((language) => {
        const button = document.createElement("button");
        button.type = "button";
        button.className = "picker-option" + (language.code === current ? " is-selected" : "");
        button.setAttribute("role", "option");
        button.setAttribute("aria-selected", String(language.code === current));
        button.dataset.value = language.code;

        const text = document.createElement("span");
        text.textContent = language.label;

        const check = document.createElement("span");
        check.className = "picker-option-check";
        check.setAttribute("aria-hidden", "true");
        check.textContent = "✓";

        button.appendChild(text);
        button.appendChild(check);

        button.addEventListener("click", () => {
            TalkToYouI18n.changeLanguage(language.code);
            updateLanguagePreferenceSubtitle();
            closeModals();
        });

        container.appendChild(button);
    });
}

/**
 * @description Monta opções de tamanho de card no modal com estado selecionado.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function renderGridPickerOptions() {
    const container = document.getElementById("grid-picker-options");
    if (!container) return;

    const current = localStorage.getItem("talktoyou_grid_pref") || "auto";
    container.innerHTML = "";

    GRID_SIZE_OPTIONS.forEach((option) => {
        const button = document.createElement("button");
        button.type = "button";
        button.className = "picker-option" + (option.value === current ? " is-selected" : "");
        button.setAttribute("role", "option");
        button.setAttribute("aria-selected", String(option.value === current));
        button.dataset.value = option.value;

        const text = document.createElement("span");
        text.textContent = getText(option.i18nKey);

        const check = document.createElement("span");
        check.className = "picker-option-check";
        check.setAttribute("aria-hidden", "true");
        check.textContent = "✓";

        button.appendChild(text);
        button.appendChild(check);

        button.addEventListener("click", () => {
            updateGridLayout(option.value);
            closeModals();
        });

        container.appendChild(button);
    });
}

/**
 * @description Sincroniza subtítulo do List Tile de idioma com a preferência atual.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function updateLanguagePreferenceSubtitle() {
    if (window.TalkToYouI18n && typeof TalkToYouI18n.updateLanguagePreferenceUI === "function") {
        TalkToYouI18n.updateLanguagePreferenceUI();
        return;
    }

    const label = document.getElementById("language-current-label");
    if (!label || !window.TalkToYouI18n) return;
    const config = TalkToYouI18n.getLanguageConfig(TalkToYouI18n.getCurrentLanguage());
    label.textContent = config.label || TalkToYouI18n.getCurrentLanguage();
}

/**
 * @description Salva a preferência de proteção contra toques repetidos (debounce) no localStorage.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function toggleDebounce() {
    const checkbox = document.getElementById("debounce-config");

    if (!checkbox) return;

    localStorage.setItem("talktoyou_debounce", String(checkbox.checked));
    checkbox.setAttribute("aria-checked", String(checkbox.checked));
}

/**
 * @description Restaura checkbox de debounce do localStorage ao iniciar.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function loadDebouncePreference() {
    const preference = localStorage.getItem("talktoyou_debounce") === "true";
    const checkbox = document.getElementById("debounce-config");

    if (checkbox) {
        checkbox.checked = preference;
        checkbox.setAttribute("aria-checked", String(preference));
    }
}





/* ----------------------------------------------------------------------
   5. RENDERIZAÇÃO DA PRANCHA
---------------------------------------------------------------------- */

/**
 * @description Renderiza a grade da prancha para uma pasta (parentId) e atualiza navegação.
 * @param {number} [parentId=0] - ID da pasta pai (0 = raiz).
 * @returns {Promise<void>}
 * @throws {Error} Não propaga; erros de Dexie podem aparecer no console.
 */
async function loadBoard(parentId = 0) {
    const boardStartedAt = (typeof performance !== "undefined" && performance.now)
        ? performance.now()
        : Date.now();

    currentParentId = parentId;

    isLearningScreen = false;

    if (window.TalkToYouLearning) {
        TalkToYouLearning.enterConfigPhase();
    }

    hideLearningFolderBar();
    hideLearningFeedback();

    const grid = document.getElementById("board-grid");
    const backBtn = document.getElementById("header-back");

    if (!grid || !backBtn) return;

    grid.innerHTML = "";

    backBtn.style.opacity = parentId === 0 ? "0" : "1";
    backBtn.style.pointerEvents = parentId === 0 ? "none" : "auto";

    await updatePathText(parentId);
    await updateCollabNotesButton(parentId);

    const items = await db.items.where("parentId").equals(parentId).toArray();

    await renderContextTabs();

    // Contextos isolados: filtram apenas a exibição da raiz (nada muda no banco).
    let displayedItems = items;
    let effectiveContextTab = "home";
    if (parentId === 0) {
        const packs = getStoredCollabPacks();
        const counts = getContextTabCounts(items, packs);
        effectiveContextTab = resolveEffectiveContextTab(workspaceProfile, activeContextTab, counts);
        displayedItems = filterRootItemsByContext(items, packs, effectiveContextTab);
    }

    /*
    ============================================================
    Card virtual do módulo Aprender
    
    Este card NÃO é salvo no banco.
    Ele aparece somente na tela inicial e somente se o módulo
    estiver ativado nas configurações.
    ============================================================
    */
    if (
        parentId === 0 &&
        effectiveContextTab === "home" &&
        window.TalkToYouLearning &&
        TalkToYouLearning.isEnabled()
    ) {
        displayedItems.push(TalkToYouLearning.getLearningCard());
    }


    if (displayedItems.length === 0) {
        const triggerImportInput = () => {
            const importInput = document.getElementById("input-import-backup");
            if (importInput) {
                importInput.click();
            }
        };

        if (parentId === 0 && workspaceProfile !== "family") {
            // Modo profissional: convite para criar, nunca "peça ao terapeuta".
            renderBoardEmptyState(grid, {
                message: getText(workspaceProfile === "school"
                    ? "contextTabs.emptySchoolOwn"
                    : "contextTabs.emptyTherapistOwn"),
                primaryLabel: getText(workspaceProfile === "school"
                    ? "workspace.newStudent"
                    : "workspace.newPatient"),
                onPrimary: () => openNewContextItemModal(),
                secondaryLabel: getText("workspace.importPackage"),
                onSecondary: triggerImportInput
            });
        } else if (parentId === 0 && effectiveContextTab !== "home") {
            renderBoardEmptyState(grid, {
                message: getText(effectiveContextTab === "school"
                    ? "contextTabs.emptySchool"
                    : "contextTabs.emptyTherapy"),
                primaryLabel: getText("contextTabs.receiveButton"),
                onPrimary: triggerImportInput
            });
        } else {
            grid.innerHTML = `
            <div class="empty-message">
                ${getText("board.empty")}
            </div>
        `;
        }

        if (window.TalkToYouTelemetry) {
            const boardEndedAt = (typeof performance !== "undefined" && performance.now)
                ? performance.now()
                : Date.now();
            TalkToYouTelemetry.markLoadBoard(boardEndedAt - boardStartedAt, parentId);
        }
        return;
    }

    displayedItems.forEach((item) => {
        try {
            if (!item || typeof item !== "object") {
                throw new Error("invalid_board_item");
            }
            grid.appendChild(createCardElement(item));
        } catch (itemError) {
            if (window.TalkToYouTelemetry) {
                TalkToYouTelemetry.log("error", "board", "BOARD_ITEM_SKIPPED", {
                    itemId: item && item.id != null ? item.id : undefined,
                    error: itemError && itemError.message ? String(itemError.message) : "render_failed"
                });
            }
        }
    });

    if (window.TalkToYouTelemetry) {
        const boardEndedAt = (typeof performance !== "undefined" && performance.now)
            ? performance.now()
            : Date.now();
        TalkToYouTelemetry.markLoadBoard(boardEndedAt - boardStartedAt, parentId);
    }
}

/**
 * @description Atualiza o texto de localização (#path-text) da pasta atual.
 * @param {number} parentId - ID da pasta exibida (0 = Início).
 * @returns {Promise<void>}
 * @throws {Error} Não propaga exceções.
 */
async function updatePathText(parentId) {
    const pathTextElement = document.getElementById("path-text");

    if (!pathTextElement) return;

    if (parentId === 0) {
        pathTextElement.innerText = getText("board.home");
        return;
    }

    const parent = await db.items.get(parentId);
    pathTextElement.innerText = parent ? getDisplayLabel(parent) : getText("board.home");
}

/**
 * @description Cria o elemento visual de um card/pasta (mesma lógica da prancha principal).
 * @param {object} item - Item do IndexedDB ou card virtual.
 * @param {{ onClick?: function(): void|Promise<void> }} [interaction] - Callback opcional no clique (ex.: módulo Aprender).
 * @returns {HTMLDivElement} Elemento de card pronto para inserir na grade.
 * @throws {Error} Não propaga exceções.
 */
function createCardElement(item, interaction = {}) {
    const displayLabel = getDisplayLabel(item);
    const card = document.createElement("div");

    card.className = `card ${item.type === "folder" ? "is-folder" : ""} ${isEmergencyPhoneItem(item) ? "is-emergency-phone" : ""}`.trim();
    card.tabIndex = 0;
    card.setAttribute("role", "button");
    const actionHint = item.type === "folder"
        ? getText("board.openFolderHint")
        : isEmergencyPhoneItem(item)
            ? getText("board.callHint")
            : getText("board.selectCardHint");
    card.setAttribute("aria-label", actionHint ? `${displayLabel}, ${actionHint}` : displayLabel);

    const activateCard = typeof interaction.onClick === "function"
        ? interaction.onClick
        : () => handleCardClick(item);

    card.addEventListener("click", activateCard);

    card.addEventListener("keydown", (event) => {
        if (event.key === "Enter" || event.key === " ") {
            event.preventDefault();
            activateCard();
        }
    });

    const image = document.createElement("img");

    /*
        A imagem também precisa respeitar o idioma quando for um
        placeholder automático de card oficial.

        Exemplo do problema corrigido:
        - texto inferior do card: WATER
        - texto dentro do desenho: ÁGUA

        Isso acontecia porque o SVG salvo no banco foi criado em português.
        Agora, se for placeholder automático, ele é gerado dinamicamente com
        o rótulo traduzido. Fotos reais escolhidas pelo usuário continuam
        preservadas.
    */
    image.src = getCardVisualImage(item, displayLabel);
    image.alt = "";
    image.setAttribute("aria-hidden", "true");

    const label = document.createElement("div");
    label.className = "card-label";
    label.textContent = displayLabel;
    label.setAttribute("aria-hidden", "true");

    card.appendChild(image);
    card.appendChild(label);

    // Selo de origem: pasta raiz de um COLLAB_PACK recebido (aditivo, sem
    // alterar rótulo, aria-label nem comportamento de clique do card).
    if (item.type === "folder") {
        const collabPack = findCollabPackByRootItemId(item.id);
        if (collabPack) {
            const badge = document.createElement("div");
            badge.className = `collab-badge${collabPack.originRole === "school" ? " is-school" : ""}`;
            badge.textContent = `${collabPack.originRole === "school" ? "🏫" : "🩺"} ${collabPack.authorName || ""}`.trim();
            badge.setAttribute("aria-hidden", "true");
            card.appendChild(badge);
        }
    }

    return card;
}

/* ----------------------------------------------------------------------
   6. NAVEGAÇÃO E CLIQUE NOS CARDS
---------------------------------------------------------------------- */

/**
 * @description Trata clique em card/pasta: Aprender, pastas, sequência CAA e debounce opcional.
 * @param {object} item - Registro Dexie ou card virtual do módulo Aprender.
 * @returns {Promise<void>}
 * @throws {Error} Não propaga; erros são registrados no console.
 */
async function handleCardClick(item) {

    /*
    ============================================================
    Módulo Aprender
    
    Intercepta os cards virtuais do módulo antes da lógica
    normal dos cards reais.
    ============================================================
    */
    if (item.type === "learning-folder") {
        await renderLearningHome();
        return;
    }
    
    if (item.id === "learning-start") {
        await handleLearningStartGame();
        return;
    }
    
    if (item.id === "learning-back") {
        await loadBoard(0);
        return;
    }


    /*
    ============================================================
    Emergência (P-18 + P-20): discagem imediata e imune ao debounce.
    A fala é disparada sem await; o debounce motor nunca bloqueia o tel:.
    ============================================================
    */
    if (isEmergencyPhoneItem(item)) {
        const sanitized = sanitizePhoneNumber(item.telephone);
        updateSentenceBar(buildSentenceBarPhrase([item]), Boolean(sanitized));

        if (!sanitized) {
            const label = getDisplayLabel(item);
            const message = getText("messages.emergencyMissingPhone").replace("{label}", label);
            showAppToast(message);
            if (typeof speakText === "function") {
                speakText(message, () => updateSentenceBar(buildSentenceBarPhrase([item]), false));
            }
            return;
        }

        if (typeof playSequenceFluida === "function") {
            const speechPromise = playSequenceFluida([item]);
            if (speechPromise && typeof speechPromise.then === "function") {
                const done = () => updateSentenceBar(buildSentenceBarPhrase([item]), false);
                speechPromise.then(done, done);
            }
        }

        window.location.href = "tel:" + sanitized;
        return;
    }

    const useDebounce = localStorage.getItem("talktoyou_debounce") === "true";

    if (useDebounce && isBusy) return;

    if (useDebounce) {
        isBusy = true;
    }

    let speechToken = null;

    try {
        if (item.type === "folder") {
            pathHistory.push(currentParentId);
            window.history.pushState({ pathId: item.id }, "");
            await loadBoard(item.id);

            if (useDebounce) {
                isBusy = false;
            }

            return;
        }

        const sequence = [];

        if (currentParentId !== 0) {
            const parent = await db.items.get(currentParentId);

            if (parent) {
                sequence.push(parent);
            }
        }

        sequence.push(item);

        updateSentenceBar(buildSentenceBarPhrase(sequence), true);
        speechToken = typeof beginSpeechGeneration === "function"
            ? beginSpeechGeneration()
            : null;

        if (typeof playSequenceFluida === "function") {
            await playSequenceFluida(sequence, speechToken);
        }

        updateSentenceBar(buildSentenceBarPhrase(sequence), false);
    } catch (error) {
        console.error("Erro ao executar clique no card:", error);
        updateSentenceBar("", false);
    } finally {
        if (useDebounce && speechToken !== null) {
            let observedToken = speechToken;
            const releaseWhenCurrent = () => {
                const current = typeof getSpeechGeneration === "function"
                    ? getSpeechGeneration()
                    : observedToken;
                if (observedToken === null || current === observedToken) {
                    isBusy = false;
                    return;
                }
                // Fala mais recente assumiu o estado: adota o novo token e
                // aguarda uma nova janela de debounce antes de liberar.
                observedToken = current;
                setTimeout(releaseWhenCurrent, 1200);
            };
            setTimeout(releaseWhenCurrent, 1200);
        }
    }
}

/**
 * @description Volta uma pasta na hierarquia ou sai do módulo Aprender para a raiz.
 * @returns {Promise<void>}
 * @throws {Error} Não propaga exceções.
 */
async function navigateBack() {
    if (isLearningScreen) {
        isLearningScreen = false;

        if (window.TalkToYouLearning) {
            TalkToYouLearning.enterConfigPhase();
        }

        hideLearningFolderBar();
        await loadBoard(0);
        return;
    }

    const previousId = pathHistory.length > 0 ? pathHistory.pop() : 0;
    await loadBoard(previousId);
}

/* ----------------------------------------------------------------------
   7. MENU E MODAIS
---------------------------------------------------------------------- */

/**
 * @description Abre ou fecha o menu lateral (#side-menu) e o overlay.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function toggleMenu() {
    const menu = document.getElementById("side-menu");
    const overlay = document.getElementById("menu-overlay");

    if (!menu || !overlay) return;

    const isOpening = !menu.classList.contains("open");

    menu.classList.toggle("open");
    overlay.style.display = menu.classList.contains("open") ? "block" : "none";

    if (isOpening) {
        const firstItem = menu.querySelector(".menu-item, button, select, a");

        if (firstItem && typeof firstItem.focus === "function") {
            setTimeout(() => firstItem.focus(), 80);
        }
    }
}

/**
 * @description Retorna o primeiro modal visível na tela.
 * @returns {HTMLElement|null} Modal aberto ou null.
 * @throws {Error} Não propaga exceções.
 */
function getOpenModalElement() {
    return (
        Array.from(document.querySelectorAll(".modal")).find(
            (modal) => modal.style.display && modal.style.display !== "none"
        ) || null
    );
}

/**
 * @description Lista elementos focáveis dentro de um container (modal).
 * @param {HTMLElement} container - Modal ou painel.
 * @returns {HTMLElement[]} Elementos focáveis visíveis.
 * @throws {Error} Não propaga exceções.
 */
function getFocusableElementsWithin(container) {
    if (!container) {
        return [];
    }

    const selector = [
        "a[href]",
        "button:not([disabled])",
        "textarea:not([disabled])",
        "input:not([disabled])",
        "select:not([disabled])",
        "[tabindex]:not([tabindex=\"-1\"])"
    ].join(", ");

    return Array.from(container.querySelectorAll(selector)).filter((element) => {
        return element.offsetParent !== null || element === document.activeElement;
    });
}

/**
 * @description Mantém o foco do Tab circulando apenas dentro do modal aberto.
 * @param {KeyboardEvent} event - Evento keydown.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function handleModalFocusTrapKeydown(event) {
    if (event.key !== "Tab" || !activeModalForFocusTrap) {
        return;
    }

    const focusable = getFocusableElementsWithin(activeModalForFocusTrap);

    if (focusable.length === 0) {
        return;
    }

    const first = focusable[0];
    const last = focusable[focusable.length - 1];
    const active = document.activeElement;

    if (event.shiftKey && active === first) {
        event.preventDefault();
        last.focus();
        return;
    }

    if (!event.shiftKey && active === last) {
        event.preventDefault();
        first.focus();
    }
}

/**
 * @description Ativa focus trap no modal exibido.
 * @param {HTMLElement} modal - Elemento .modal visível.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function attachModalFocusTrap(modal) {
    detachModalFocusTrap();
    activeModalForFocusTrap = modal;
    modalFocusTrapListener = handleModalFocusTrapKeydown;
    document.addEventListener("keydown", modalFocusTrapListener);
}

/**
 * @description Remove focus trap ao fechar modais.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function detachModalFocusTrap() {
    if (modalFocusTrapListener) {
        document.removeEventListener("keydown", modalFocusTrapListener);
        modalFocusTrapListener = null;
    }

    activeModalForFocusTrap = null;
}

/**
 * @description Fecha modal aberto ou menu lateral ao pressionar Escape.
 * @param {KeyboardEvent} event - Evento keydown global.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function handleGlobalEscapeKey(event) {
    if (event.key !== "Escape") {
        return;
    }

    // Preferência: fechar diálogo aberto antes do menu lateral.
    if (getOpenModalElement()) {
        closeModals();
        event.preventDefault();
        return;
    }

    const menu = document.getElementById("side-menu");

    if (menu && menu.classList.contains("open")) {
        toggleMenu();
        event.preventDefault();
    }
}

/**
 * @description Registra atalhos globais de teclado (Escape e focus trap via Tab).
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function configureGlobalKeyboardAccessibility() {
    document.addEventListener("keydown", handleGlobalEscapeKey);
}

/**
 * @description Fecha todos os modais e restaura o foco anterior.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function closeModals() {
    detachModalFocusTrap();

    document.querySelectorAll(".modal").forEach((modal) => {
        modal.style.display = "none";
    });

    if (lastFocusedElement && typeof lastFocusedElement.focus === "function") {
        setTimeout(() => lastFocusedElement.focus(), 50);
    }
}

/**
 * @description Abre modais do app (add, edit, manage, factory-reset, diagnostics) com foco acessível.
 * @param {string} mode - add | edit | manage | factory-reset | diagnostics.
 * @param {number|null} [itemId=null] - ID do item em modo edit.
 * @returns {Promise<void>}
 * @throws {Error} Não propaga exceções.
 */
async function openModal(mode, itemId = null) {
    lastFocusedElement = document.activeElement;

    closeModals();

    const menu = document.getElementById("side-menu");

    if (mode !== "edit" && menu && menu.classList.contains("open")) {
        toggleMenu();
    }

    if (mode === "factory-reset" || mode === "clear-data") {
        showModal("factory-reset-modal", "btn-cancel-factory-reset");
        return;
    }

    if (mode === "diagnostics") {
        await openDiagnosticsModal();
        return;
    }

    if (mode === "manage") {
        await openManageModal();
        return;
    }

    await prepareParentSelect();

    if (mode === "add") {
        resetForm();

        setText("modal-title", "modal.add");
        setDisplay("btn-delete", "none");

        const parentInput = document.getElementById("item-parent");
        if (parentInput) {
            parentInput.value = currentParentId || 0;
        }

        const composeCheckbox = document.getElementById("item-compose-mode");
        if (composeCheckbox) {
            composeCheckbox.checked = false;
        }

        updateItemTypeFormVisibility();
        showModal("form-modal", "item-label");
        return;
    }

    if (mode === "edit") {
        await openEditModal(itemId);
    }
}

/**
 * @description Exibe modal, aplica focus trap e opcionalmente foca um controle inicial.
 * @param {string} modalId - ID do elemento .modal.
 * @param {string|null} [focusElementId=null] - ID do elemento a receber foco.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function showModal(modalId, focusElementId = null) {
    const modal = document.getElementById(modalId);

    if (!modal) {
        return;
    }

    modal.style.display = "flex";
    attachModalFocusTrap(modal);

    if (modal.classList.contains("modal-centered") && !modal.dataset.backdropBound) {
        modal.dataset.backdropBound = "1";
        modal.addEventListener("click", (event) => {
            if (event.target === modal) {
                closeModals();
            }
        });
    }

    const focusTargetId = focusElementId || modal.querySelector(
        "button, [href], input, select, textarea, [tabindex]:not([tabindex=\"-1\"])"
    )?.id;

    if (focusTargetId) {
        setTimeout(() => {
            document.getElementById(focusTargetId)?.focus();
        }, 100);
    } else {
        const firstOption = modal.querySelector(".picker-option");
        if (firstOption) {
            setTimeout(() => firstOption.focus(), 100);
        }
    }
}

/**
 * @description Abre o modal de doação (PIX) a partir do menu lateral.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function openDonationModal() {
    lastFocusedElement = document.activeElement;

    const menu = document.getElementById("side-menu");

    if (menu && menu.classList.contains("open")) {
        toggleMenu();
    }

    document.querySelectorAll(".modal").forEach((modal) => {
        modal.style.display = "none";
    });

    detachModalFocusTrap();
    showModal("donation-modal", "btn-copy-pix-modal");
}

/**
 * @description Abre o modal de relatório de diagnóstico local.
 * @returns {Promise<void>}
 */
async function openDiagnosticsModal() {
    if (!window.TalkToYouTelemetry) {
        alert(getText("diagnostics.unavailable"));
        return;
    }

    try {
        const summary = document.getElementById("diagnostics-summary");
        if (summary) {
            summary.innerHTML = await TalkToYouTelemetry.buildReportSummaryHtml();
        }

        const reportField = document.getElementById("diagnostics-report-text");
        if (reportField) {
            reportField.value = await TalkToYouTelemetry.buildReportText();
        }
    } catch (error) {
        console.error("Erro ao montar relatório de diagnóstico:", error);
        if (window.TalkToYouTelemetry && typeof TalkToYouTelemetry.captureError === "function") {
            TalkToYouTelemetry.captureError("UI", error, { event: "OPEN_DIAGNOSTICS_FAILED" });
        }
    }

    showModal("diagnostics-modal", "btn-copy-diagnostics");
}

/**
 * @description Compartilha o relatório via Web Share API (fallback: copiar).
 * @returns {Promise<void>}
 */
async function shareDiagnosticsReport() {
    if (!window.TalkToYouTelemetry) {
        alert(getText("diagnostics.unavailable"));
        return;
    }

    try {
        const result = await TalkToYouTelemetry.shareReport();

        if (result === "shared") {
            alert(getText("diagnostics.shareSuccess"));
            return;
        }

        if (result === "copied") {
            alert(getText("diagnostics.copyFallback"));
            return;
        }

        alert(getText("diagnostics.shareFailed"));
    } catch (error) {
        console.error("Erro ao compartilhar relatório:", error);
        alert(getText("diagnostics.shareFailed"));
    }
}

/**
 * @description Copia o relatório técnico para a área de transferência.
 * @returns {Promise<void>}
 */
async function copyDiagnosticsReport() {
    if (!window.TalkToYouTelemetry) {
        alert(getText("diagnostics.unavailable"));
        return;
    }

    try {
        const ok = await TalkToYouTelemetry.copyReport();
        alert(ok ? getText("diagnostics.copySuccess") : getText("diagnostics.shareFailed"));
    } catch (error) {
        console.error("Erro ao copiar relatório:", error);
        alert(getText("diagnostics.shareFailed"));
    }
}

/**
 * @description Exporta o relatório como arquivo .txt (download Blob).
 * @returns {Promise<void>}
 */
async function exportDiagnosticsReport() {
    if (!window.TalkToYouTelemetry || typeof TalkToYouTelemetry.exportTxt !== "function") {
        alert(getText("diagnostics.unavailable"));
        return;
    }

    try {
        const fileName = await TalkToYouTelemetry.exportTxt();
        alert(`${getText("diagnostics.exportSuccess")} ${fileName}`);
    } catch (error) {
        console.error("Erro ao exportar relatório:", error);
        if (window.TalkToYouTelemetry && typeof TalkToYouTelemetry.captureError === "function") {
            TalkToYouTelemetry.captureError("UI", error, { event: "EXPORT_TXT_FAILED" });
        }
        alert(getText("diagnostics.exportFailed"));
    }
}

/**
 * @description Limpa o histórico local de logs técnicos.
 * @returns {Promise<void>}
 */
async function clearDiagnosticsLogs() {
    if (!window.TalkToYouTelemetry) {
        alert(getText("diagnostics.unavailable"));
        return;
    }

    if (!confirm(getText("diagnostics.clearConfirm"))) {
        return;
    }

    try {
        await TalkToYouTelemetry.clearLogs();

        const summary = document.getElementById("diagnostics-summary");
        if (summary) {
            summary.innerHTML = await TalkToYouTelemetry.buildReportSummaryHtml();
        }

        const reportField = document.getElementById("diagnostics-report-text");
        if (reportField) {
            reportField.value = await TalkToYouTelemetry.buildReportText();
        }

        alert(getText("diagnostics.clearSuccess"));
    } catch (error) {
        console.error("Erro ao limpar logs de diagnóstico:", error);
    }
}

/**
 * @description Preenche #item-parent com pastas do IndexedDB para o formulário CRUD.
 * @returns {Promise<void>}
 * @throws {Error} Não propaga exceções.
 */
async function prepareParentSelect() {
    const parentSelect = document.getElementById("item-parent");

    if (!parentSelect) return;

    parentSelect.innerHTML = `<option value="0">${getText("board.home")}</option>`;

    const folders = await db.items.where("type").equals("folder").toArray();

    folders.forEach((folder) => {
        const option = document.createElement("option");

        option.value = folder.id;
        option.textContent = `📁 ${getDisplayLabel(folder).toUpperCase()}`;

        parentSelect.appendChild(option);
    });
}

/**
 * @description Lista todos os itens em #manage-list ordenados por rótulo exibido.
 * @returns {Promise<void>}
 * @throws {Error} Não propaga exceções.
 */
async function openManageModal() {
    const list = document.getElementById("manage-list");

    if (!list) return;

    list.innerHTML = "";

    const allItems = await db.items.toArray();

    /*
        Ordena a lista de gerenciamento em ordem alfabética.

        Importante:
        Usamos getDisplayLabel(item), e não item.label diretamente,
        porque o texto exibido pode variar conforme:
        - idioma selecionado;
        - nome personalizado por idioma;
        - cards oficiais traduzidos;
        - cards criados pelo usuário.

        Isso melhora a usabilidade para cuidadores, familiares,
        terapeutas e professores que precisam localizar rapidamente
        um card específico.
    */
    allItems.sort((a, b) => {
        const labelA = getDisplayLabel(a).toLocaleLowerCase();
        const labelB = getDisplayLabel(b).toLocaleLowerCase();
    
        return labelA.localeCompare(labelB);
    });

    allItems.forEach((item) => {
        const row = document.createElement("div");
        const label = document.createElement("span");
        const button = document.createElement("button");

        label.textContent = `${item.type === "folder" ? "📁" : "🟦"} ${getDisplayLabel(item)}`;

        button.type = "button";
        button.className = "btn btn-secondary";
        button.style.width = "auto";
        button.style.margin = "0";
        button.style.padding = "5px 10px";
        button.textContent = getText("messages.edit");
        button.addEventListener("click", () => openModal("edit", item.id));

        row.appendChild(label);
        row.appendChild(button);
        list.appendChild(row);
    });

    showModal("manage-modal");
}

/**
 * @description Carrega item no formulário de edição e exibe #form-modal.
 * @param {number} itemId - ID do registro em db.items.
 * @returns {Promise<void>}
 * @throws {Error} Não propaga exceções.
 */
async function openEditModal(itemId) {
    resetForm();

    const item = await db.items.get(itemId);

    if (!item) return;

    setValue("edit-id", item.id);

    /*
        Nome exibido no formulário de edição.

        Para cards oficiais, o campo mostra o texto do idioma atual.
        Se já houver personalização naquele idioma, mostra a personalização.
        Caso contrário, mostra a tradução oficial do sistema.

        Para cards criados pelo usuário, continua mostrando o label normal.
    */
    currentEditLanguage = getCurrentContentLanguage();
    const labelForForm = getDisplayLabel(item, currentEditLanguage);
    currentEditOriginalLabelValue = labelForForm;

    setValue("item-label", labelForForm);
    setValue("item-type", item.type);
    setValue("item-parent", item.parentId ?? 0);
    setValue("item-alarm", item.alarmTime || "");
    setValue("item-telephone", item.telephone || "");

    currentImageBase64 = item.image || null;

    setTextContent("photo-status", item.image ? getText("modal.photoOk") : getText("modal.photo"));
    setTextContent("record-status", item.audioBlob ? getText("modal.audioSaved") : getText("modal.record"));

    setDisplay("btn-delete", "block");

    const composeCheckbox = document.getElementById("item-compose-mode");

    if (composeCheckbox) {
        composeCheckbox.checked = item.composeMode === true;
    }

    updateItemTypeFormVisibility();

    showModal("form-modal", "item-label");
}

/* ----------------------------------------------------------------------
   8. CRUD DOS ITENS
---------------------------------------------------------------------- */

/**
 * @description Verifica se mover/criar pasta com parentId geraria ciclo na hierarquia.
 * @description O novo pai não pode ser a própria pasta nem um de seus descendentes.
 * @param {number|string|null|undefined} folderId - ID da pasta editada (ausente ao criar).
 * @param {number|string} newParentId - parentId escolhido no formulário.
 * @returns {Promise<boolean>} true se a operação criaria ciclo.
 * @throws {Error} Não propaga exceções.
 */
async function wouldCreateCycle(folderId, newParentId) {
    const numericNewParent = parseInt(newParentId, 10);

    if (Number.isNaN(numericNewParent) || numericNewParent === 0) {
        return false;
    }

    const numericFolderId = folderId != null && folderId !== ""
        ? parseInt(folderId, 10)
        : NaN;

    if (Number.isNaN(numericFolderId)) {
        return false;
    }

    if (numericNewParent === numericFolderId) {
        return true;
    }

    return await isFolderDescendant(numericNewParent, numericFolderId);
}

/**
 * @description Percorre ancestrais de candidateId até a raiz (detecção recursiva de ciclo).
 * @param {number} candidateId - ID a subir na árvore (ex.: novo parentId).
 * @param {number} ancestorId - Pasta que não pode ser ancestral de candidateId.
 * @param {Set<number>} [visited] - IDs já visitados (proteção contra dados corrompidos).
 * @returns {Promise<boolean>} true se ancestorId for ancestral de candidateId.
 * @throws {Error} Não propaga exceções.
 */
async function isFolderDescendant(candidateId, ancestorId, visited = new Set()) {
    if (!candidateId || candidateId === 0) {
        return false;
    }

    if (visited.has(candidateId)) {
        return true;
    }

    visited.add(candidateId);

    if (candidateId === ancestorId) {
        return true;
    }

    const item = await db.items.get(candidateId);

    if (!item) {
        return false;
    }

    const parentId = parseInt(item.parentId, 10) || 0;

    if (parentId === 0) {
        return false;
    }

    return await isFolderDescendant(parentId, ancestorId, visited);
}

/**
 * @description Salva ou atualiza item do formulário CRUD (customLabels por idioma em cards oficiais).
 * @returns {Promise<void>}
 * @throws {Error} Não propaga; exibe alert com messages.saveError em falha de Dexie.
 */
async function saveCRUDItem() {
    const labelInput = document.getElementById("item-label");
    const labelValue = labelInput ? labelInput.value.trim() : "";

    if (!labelValue) {
        alert(getText("messages.nameRequired"));
        return;
    }

    const id = getValue("edit-id");

    const itemType = getValue("item-type") || "card";

    const data = {
        label: labelValue,
        type: itemType,
        parentId: parseInt(getValue("item-parent") || "0", 10),
        image: currentImageBase64 || getPlaceholderImage(labelValue),
        composeMode: itemType === "folder"
            ? document.getElementById("item-compose-mode")?.checked === true
            : false,
        alarmTime: "",
        telephone: ""
    };

    if (itemType === "card") {
        data.alarmTime = getValue("item-alarm") || "";
    } else if (itemType === "emergency-phone") {
        data.telephone = sanitizePhoneNumber(getValue("item-telephone") || "") || "";
    }

    if (typeof recordedAudioBlob !== "undefined" && recordedAudioBlob) {
        data.audioBlob = recordedAudioBlob;
    }

    if (itemType === "folder") {
        const cycleFolderId = id ? parseInt(id, 10) : null;

        if (await wouldCreateCycle(cycleFolderId, data.parentId)) {
            alert(getText("messages.folderCycle"));
            return;
        }
    }

    try {
        if (id) {
            const numericId = parseInt(id, 10);
            const oldItem = await db.items.get(numericId);

            /*
                Personalização de texto por idioma.

                Se o item editado é um card oficial do sistema, não devemos
                substituir o label original do banco. O label original mantém
                o vínculo com a pré-carga, tradução, ícone, impressão e futuras
                migrações.

                Quando o usuário altera o nome em um idioma específico, salvamos
                em customLabels[idioma].

                Exemplo:
                customLabels: {
                    "pt-BR": "Hora de acordar",
                    "en-US": "Wake up now",
                    "es-ES": "Hora de despertar"
                }

                Isso permite que o mesmo card tenha rótulos personalizados por
                idioma, sem tradução automática e sem afetar os demais idiomas.
            */
            if (oldItem && oldItem.systemKey) {
                const editingLanguage = currentEditLanguage || getCurrentContentLanguage();
                const officialLabel = getOfficialDisplayLabel(oldItem, editingLanguage);
                const customLabels = { ...(oldItem.customLabels || {}) };

                data.label = oldItem.label || labelValue;

                /*
                    Se o texto digitado for diferente do texto oficial daquele
                    idioma, ele vira uma personalização daquele idioma.

                    Se for igual ao oficial, removemos a personalização daquele
                    idioma, permitindo que o card volte a acompanhar o dicionário
                    oficial do i18n.js.
                */
                if (labelValue && labelValue !== officialLabel) {
                    customLabels[editingLanguage] = labelValue;
                } else {
                    delete customLabels[editingLanguage];
                }

                data.customLabels = customLabels;
                data.customLabelsUpdatedAt = new Date().toISOString();

                /*
                    Compatibilidade com versões intermediárias.
                    customLabel era um campo único antigo. A partir desta versão,
                    a referência correta é customLabels por idioma.
                */
                data.customLabel = undefined;
                data.customLabelUpdatedAt = undefined;
            }

            if (oldItem && oldItem.audioBlob && !data.audioBlob) {
                data.audioBlob = oldItem.audioBlob;
            }

            await db.items.update(numericId, data);
        } else {
            const newItemId = await db.items.add(data);
            // Criação na raiz em perfil profissional registra o contexto.
            if (Number(data.parentId) === 0) {
                registerContextRootForCurrentProfile(newItemId);
            }
        }

        closeModals();
        await loadBoard(data.parentId);
    } catch (error) {
        console.error("Erro ao salvar:", error);
        alert(getText("messages.saveError"));
    }
}

/**
 * @description Exclui item em edição e descendentes após confirmação do usuário.
 * @returns {Promise<void>}
 * @throws {Error} Não propaga exceções.
 */
async function deleteItem() {
    const id = parseInt(getValue("edit-id"), 10);

    if (!id) return;

    if (!confirm(getText("messages.confirmDelete"))) return;

    await deleteItemAndChildren(id);
    unregisterContextRoot(id);

    closeModals();
    await loadBoard(0);
}

/**
 * @description Remove recursivamente um item e todos os filhos no IndexedDB.
 * @param {number} id - ID do item raiz da exclusão.
 * @returns {Promise<void>}
 * @throws {Error} Pode propagar falhas de transação Dexie.
 */
async function deleteItemAndChildren(id) {
    const children = await db.items.where("parentId").equals(id).toArray();

    for (const child of children) {
        await deleteItemAndChildren(child.id);
    }

    await db.items.delete(id);
}

/**
 * @description Limpa campos do formulário de card/pasta para inclusão ou nova edição.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function resetForm() {
    currentEditLanguage = getCurrentContentLanguage();
    currentEditOriginalLabelValue = "";

    setValue("edit-id", "");
    setValue("item-label", "");
    setValue("item-alarm", "");
    setValue("item-telephone", "");
    setValue("item-type", "card");

    currentImageBase64 = null;

    if (typeof recordedAudioBlob !== "undefined") {
        recordedAudioBlob = null;
    }

    setTextContent("photo-status", getText("modal.photo"));
    setTextContent("record-status", getText("modal.record"));

    const composeCheckbox = document.getElementById("item-compose-mode");

    if (composeCheckbox) {
        composeCheckbox.checked = false;
    }

    updateItemTypeFormVisibility();
}

/* ----------------------------------------------------------------------
   9. PROCESSAMENTO DE IMAGEM
---------------------------------------------------------------------- */

/**
 * @description Redimensiona foto selecionada para 300×300 JPEG e atualiza currentImageBase64.
 * @param {HTMLInputElement} input - Input file com a imagem escolhida.
 * @returns {void}
 * @throws {Error} Não propaga exceções de FileReader/canvas.
 */
function processImage(input) {
    if (!input.files || !input.files[0]) return;

    const reader = new FileReader();

    reader.onload = function(event) {
        const image = new Image();

        image.onload = function() {
            const canvas = document.getElementById("resize-canvas");

            if (!canvas) return;

            const context = canvas.getContext("2d");

            canvas.width = 300;
            canvas.height = 300;

            context.clearRect(0, 0, 300, 300);
            context.drawImage(image, 0, 0, 300, 300);

            currentImageBase64 = canvas.toDataURL("image/jpeg", 0.7);

            setTextContent("photo-status", getText("modal.photoOk"));
        };

        image.src = event.target.result;
    };

    reader.readAsDataURL(input.files[0]);
}

/* ----------------------------------------------------------------------
   10. BACKUP COM SUPORTE A ÁUDIO
---------------------------------------------------------------------- */

/** @description Versão do formato JSON de exportação/importação. @type {number} */
const BACKUP_FORMAT_VERSION = 3;

/** @description Tamanho máximo do arquivo de backup em bytes (~25 MB). @type {number} */
const BACKUP_MAX_FILE_BYTES = 25 * 1024 * 1024;

/** @description Tamanho máximo do texto JSON após leitura (~20 MB). @type {number} */
const BACKUP_MAX_JSON_CHARS = 20 * 1024 * 1024;

/** @description Quantidade máxima de itens aceitos num backup. @type {number} */
const BACKUP_MAX_ITEMS = 2000;

/** @description Tamanho máximo por campo image/base64 em um item (~4 MB). @type {number} */
const BACKUP_MAX_ITEM_IMAGE_CHARS = 4 * 1024 * 1024;

/**
 * @description Converte Blob de áudio em data URL base64 para exportação de backup.
 * @param {Blob|null} blob - Áudio gravado ou null.
 * @returns {Promise<string|null>} Data URL ou null se blob ausente.
 * @throws {Error} Rejeita a Promise em falha do FileReader.
 */
function blobToBase64(blob) {
    return new Promise((resolve, reject) => {
        if (!blob) {
            resolve(null);
            return;
        }

        const reader = new FileReader();

        reader.onloadend = () => resolve(reader.result);
        reader.onerror = reject;

        reader.readAsDataURL(blob);
    });
}

/**
 * @description Restaura Blob de áudio a partir de string base64 do backup.
 * @param {string} base64 - Data URL ou base64 puro.
 * @param {string} [fallbackType="audio/webm"] - MIME se não estiver no prefixo data:.
 * @returns {Blob|null} Blob decodificado ou null se entrada inválida.
 * @throws {Error} Não propaga; retorna null em entrada inválida.
 */
function base64ToBlob(base64, fallbackType = "audio/webm") {
    if (!base64 || typeof base64 !== "string") return null;

    const parts = base64.split(",");
    const metadata = parts[0] || "";
    const data = parts[1] || "";
    const mimeMatch = metadata.match(/data:(.*?);base64/);
    const mimeType = mimeMatch ? mimeMatch[1] : fallbackType;
    const binary = atob(data);
    const array = new Uint8Array(binary.length);

    for (let i = 0; i < binary.length; i++) {
        array[i] = binary.charCodeAt(i);
    }

    return new Blob([array], { type: mimeType });
}

/**
 * @description Clona itens do banco convertendo audioBlob para campos serializáveis no JSON.
 * @param {Array<object>} items - Registros de db.items.
 * @returns {Promise<Array<object>>} Itens prontos para JSON.stringify.
 * @throws {Error} Rejeita se blobToBase64 falhar.
 */
async function prepararItensParaBackup(items) {
    const convertedItems = [];

    for (const item of items) {
        const clone = { ...item };

        if (clone.audioBlob instanceof Blob) {
            clone.audioBlobBase64 = await blobToBase64(clone.audioBlob);
            clone.audioBlobType = clone.audioBlob.type || "audio/webm";
            delete clone.audioBlob;
        }

        convertedItems.push(clone);
    }

    return convertedItems;
}

/**
 * @description Reconstrói audioBlob a partir de campos base64 após parse do backup.
 * @param {Array<object>} items - Itens do arquivo importado.
 * @returns {Array<object>} Itens prontos para bulkAdd no Dexie.
 * @throws {Error} Não propaga exceções.
 */
function restaurarItensDoBackup(items) {
    return items.map((item) => {
        const clone = { ...item };

        if (clone.audioBlobBase64) {
            clone.audioBlob = base64ToBlob(clone.audioBlobBase64, clone.audioBlobType);
            delete clone.audioBlobBase64;
            delete clone.audioBlobType;
        }

        return clone;
    });
}

/**
 * @description Normaliza itens validados e descarta referências de mídia externas ao JSON.
 * Referências relativas do Android (ex.: `images/...`, `audio/...`) não apontam para
 * arquivos acessíveis no navegador; mantê-las geraria imagem quebrada e áudio mudo.
 * @param {Array<object>} items - Itens já aprovados por validateBackupStructure.
 * @returns {{ items: Array<object>, externalMediaDiscarded: number }}
 */
function normalizeBackupItems(items) {
    const validLanguages = new Set(["pt-BR", "en-US", "es-ES"]);
    let externalMediaDiscarded = 0;

    const normalized = items.map((item) => {
        const clone = { ...item };

        clone.id = typeof clone.id === "number" ? clone.id : parseInt(clone.id, 10);
        clone.parentId = clone.parentId == null ? 0 : (parseInt(clone.parentId, 10) || 0);

        if (isEmergencyPhoneItem(clone)) {
            clone.telephone = sanitizePhoneNumber(clone.telephone) || "";
        } else {
            clone.telephone = "";
        }

        clone.composeMode = clone.type === "folder"
            ? (clone.composeMode === true || clone.composeMode === "true" || clone.composeMode === 1)
            : false;

        if (clone.customLabels && typeof clone.customLabels === "object" && !Array.isArray(clone.customLabels)) {
            const labels = {};
            Object.keys(clone.customLabels).forEach((language) => {
                const value = clone.customLabels[language];
                if (validLanguages.has(language) && typeof value === "string" && value.trim()) {
                    labels[language] = value.trim();
                }
            });
            clone.customLabels = labels;
        } else if (clone.customLabels != null) {
            clone.customLabels = {};
        }

        if (clone.isEmergency != null) {
            clone.isEmergency = clone.isEmergency === true || clone.isEmergency === "true" || clone.isEmergency === 1;
        }

        // Áudio: só permanece se vier embutido (base64/data URL) no próprio JSON.
        if (!clone.audioBlobBase64 && typeof clone.audioPath === "string" && clone.audioPath.trim()) {
            const audioPath = clone.audioPath.trim();
            if (audioPath.startsWith("data:")) {
                clone.audioBlobBase64 = audioPath;
            } else {
                externalMediaDiscarded += 1;
            }
            delete clone.audioPath;
        } else if (clone.audioPath != null) {
            delete clone.audioPath;
        }

        // Imagem: só permanece se for data URL embutida; relativa vira placeholder/emoji.
        if (typeof clone.image === "string" && clone.image.trim() && !clone.image.trim().startsWith("data:")) {
            externalMediaDiscarded += 1;
            clone.image = "";
        }

        return clone;
    });

    return { items: normalized, externalMediaDiscarded };
}

/**
 * @description Valida um item individual do backup (padrão v3 / legado).
 * @param {*} item - Entrada do array items.
 * @param {number} index - Índice para mensagens de erro.
 * @returns {{ ok: boolean, error?: string }} Resultado da validação do item.
 * @throws {Error} Não propaga exceções.
 */
function validateBackupItem(item, index) {
    if (!item || typeof item !== "object" || Array.isArray(item)) {
        return { ok: false, error: `item[${index}]` };
    }

    if (typeof item.label !== "string" || !item.label.trim()) {
        return { ok: false, error: `item[${index}].label` };
    }

    if (item.type !== "folder" && item.type !== "card" && item.type !== "emergency-phone" && item.type !== "phone") {
        return { ok: false, error: `item[${index}].type` };
    }

    if ((item.type === "emergency-phone" || item.type === "phone") && item.telephone != null && typeof item.telephone !== "string") {
        return { ok: false, error: `item[${index}].telephone` };
    }

    const numericId = typeof item.id === "number" ? item.id : parseInt(item.id, 10);
    if (!Number.isInteger(numericId) || numericId <= 0) {
        return { ok: false, error: `item[${index}].id` };
    }

    const parentId = item.parentId;

    if (
        parentId !== 0 &&
        parentId !== "0" &&
        parentId != null &&
        Number.isNaN(parseInt(parentId, 10))
    ) {
        return { ok: false, error: `item[${index}].parentId` };
    }

    if (item.image != null && typeof item.image === "string") {
        if (item.image.length > BACKUP_MAX_ITEM_IMAGE_CHARS) {
            return { ok: false, error: `item[${index}].image` };
        }
    }

    if (item.audioBlobBase64 != null && typeof item.audioBlobBase64 === "string") {
        if (item.audioBlobBase64.length > BACKUP_MAX_ITEM_IMAGE_CHARS) {
            return { ok: false, error: `item[${index}].audioBlobBase64` };
        }
    }

    return { ok: true };
}

/**
 * @description Valida estrutura do backup TalkToYou v3 (ou array legado) antes de apagar o banco.
 * @param {*} parsed - Conteúdo já parseado do JSON.
 * @returns {{ ok: boolean, items?: Array<object>, error?: string }} Estrutura validada ou erro.
 * @throws {Error} Não propaga exceções.
 */
function validateBackupStructure(parsed) {
    if (parsed == null) {
        return { ok: false, error: "empty" };
    }

    let items = null;
    let isV3Envelope = false;

    if (Array.isArray(parsed)) {
        items = parsed;
    } else if (typeof parsed === "object") {
        const isTalkToYou = parsed.app === "TalkToYou";
        const version = parsed.version;

        if (isTalkToYou && version === BACKUP_FORMAT_VERSION && Array.isArray(parsed.items)) {
            items = parsed.items;
            isV3Envelope = true;
        } else if (Array.isArray(parsed.items) && !isTalkToYou) {
            items = parsed.items;
        } else {
            return { ok: false, error: "envelope" };
        }
    } else {
        return { ok: false, error: "type" };
    }

    if (!Array.isArray(items)) {
        return { ok: false, error: "items" };
    }

    if (items.length === 0 || items.length > BACKUP_MAX_ITEMS) {
        return { ok: false, error: "count" };
    }

    for (let i = 0; i < items.length; i++) {
        const itemCheck = validateBackupItem(items[i], i);

        if (!itemCheck.ok) {
            return { ok: false, error: itemCheck.error || "item" };
        }
    }

    const itemsById = new Map();
    for (let i = 0; i < items.length; i++) {
        const numericId = typeof items[i].id === "number"
            ? items[i].id
            : parseInt(items[i].id, 10);
        if (itemsById.has(numericId)) {
            return { ok: false, error: `item[${i}].duplicateId` };
        }
        itemsById.set(numericId, items[i]);
    }

    for (let i = 0; i < items.length; i++) {
        const rawParentId = items[i].parentId;
        const numericParentId = rawParentId == null ? 0 : parseInt(rawParentId, 10);
        if (numericParentId === 0) {
            continue;
        }
        const parent = itemsById.get(numericParentId);
        if (!parent || parent.type !== "folder") {
            return { ok: false, error: `item[${i}].parentId` };
        }
    }

    if (isV3Envelope && typeof parsed.exportedAt !== "string") {
        return { ok: false, error: "exportedAt" };
    }

    return { ok: true, items };
}

/**
 * @description Restaura snapshot anterior do IndexedDB após falha na importação.
 * @param {Array<object>} snapshot - Cópia de db.items.toArray() antes do clear.
 * @returns {Promise<boolean>} true se o rollback concluiu.
 * @throws {Error} Não propaga; retorna false e registra no console em falha.
 */
async function rollbackBackupImport(snapshot) {
    if (!Array.isArray(snapshot)) {
        return false;
    }

    try {
        await db.transaction("rw", db.items, async () => {
            await db.items.clear();

            if (snapshot.length > 0) {
                await db.items.bulkAdd(snapshot);
            }
        });

        return true;
    } catch (rollbackError) {
        console.error("Rollback da importação falhou:", rollbackError);
        return false;
    }
}

/**
 * @description Exporta prancha completa como JSON (envelope TalkToYou v3) e dispara download.
 * @returns {Promise<void>}
 * @throws {Error} Não propaga; exibe alert com messages.backupExportError.
 */
async function exportarPrancha() {
    try {
        const items = await db.items.toArray();
        const backupItems = await prepararItensParaBackup(items);

        const backup = {
            app: "TalkToYou",
            version: 3,
        
            /*
                Metadados técnicos do backup.
        
                Esses dados ajudam a saber em qual versão do app a prancha foi
                exportada, algo muito útil para manutenção, pesquisa e suporte.
            */
            appVersion: APP_RUNTIME_VERSION,
            seedVersion: APP_SEED_VERSION,
            dbSchemaVersion: APP_DB_SCHEMA_VERSION,
        
            exportedAt: new Date().toISOString(),
            language: window.TalkToYouI18n
                ? TalkToYouI18n.getCurrentLanguage()
                : "pt-BR",
            items: backupItems
        };

        const json = JSON.stringify(backup, null, 2);
        const blob = new Blob([json], { type: "application/json" });
        const url = URL.createObjectURL(blob);
        const anchor = document.createElement("a");
        const date = new Date().toISOString().slice(0, 10);

        anchor.href = url;
        anchor.download = `Backup_TalkToYou_${date}.json`;
        anchor.click();

        URL.revokeObjectURL(url);

        const menu = document.getElementById("side-menu");

        if (menu && menu.classList.contains("open")) {
            toggleMenu();
        }
    } catch (error) {
        console.error("Erro ao exportar backup:", error);
        alert(getText("messages.backupExportError"));
    }
}

/**
 * @description Importa backup JSON com validação v3, limites de tamanho e rollback lógico.
 * @param {Event} event - change do input #input-import-backup.
 * @returns {Promise<void>}
 * @throws {Error} Não propaga; tenta rollback e exibe alertas ao usuário.
 */
async function importarPrancha(event) {
    const file = event.target.files[0];

    if (!file) {
        return;
    }

    if (file.size > BACKUP_MAX_FILE_BYTES) {
        alert(getText("messages.backupFileTooLarge"));
        event.target.value = "";
        return;
    }

    const reader = new FileReader();

    reader.onload = async function(readerEvent) {
        let dbSnapshot = null;

        try {
            const rawText = readerEvent.target.result;

            if (typeof rawText !== "string" || rawText.length > BACKUP_MAX_JSON_CHARS) {
                alert(getText("messages.backupFileTooLarge"));
                return;
            }

            let parsed;

            try {
                parsed = JSON.parse(rawText);
            } catch (parseError) {
                console.error("JSON de backup inválido:", parseError);
                alert(getText("messages.invalidOrCorruptedFile"));
                return;
            }

            // Bifurcação COLLAB_PACK: merge não-destrutivo, sem tocar na rotina
            // tradicional de substituição completa abaixo (v1.2.1 preservada).
            if (parsed && typeof parsed === "object" && !Array.isArray(parsed) && parsed.packageType === "COLLAB_PACK") {
                await importCollabPack(parsed);
                return;
            }

            const validation = validateBackupStructure(parsed);

            if (!validation.ok || !validation.items) {
                alert(getText("messages.backupInvalidFormat"));
                return;
            }

            const confirmImport = confirm(getText("messages.confirmImport"));

            if (!confirmImport) {
                return;
            }

            const normalizedBackup = normalizeBackupItems(validation.items);
            const restoredItems = restaurarItensDoBackup(normalizedBackup.items);

            dbSnapshot = await db.items.toArray();

            await db.transaction("rw", db.items, async () => {
                await db.items.clear();
                await db.items.bulkAdd(restoredItems);
            });

            let successMessage = getText("messages.backupImported");
            if (normalizedBackup.externalMediaDiscarded > 0) {
                successMessage += "\n\n" + getText("messages.backupExternalMediaDiscarded")
                    .replace("{count}", String(normalizedBackup.externalMediaDiscarded));
            }
            alert(successMessage);
            location.reload();
        } catch (error) {
            console.error("Erro ao importar backup:", error);

            if (dbSnapshot) {
                const rolledBack = await rollbackBackupImport(dbSnapshot);

                if (rolledBack) {
                    alert(getText("messages.backupImportFailedRollback"));
                } else {
                    alert(getText("messages.backupImportFailedNoRollback"));
                }
            } else {
                alert(getText("messages.invalidOrCorruptedFile"));
            }
        } finally {
            event.target.value = "";
        }
    };

    reader.onerror = function() {
        alert(getText("messages.invalidOrCorruptedFile"));
        event.target.value = "";
    };

    reader.readAsText(file);
}

/* ----------------------------------------------------------------------
   10.1 PACOTES COLABORATIVOS (COLLAB_PACK v3) — Terapeuta / Escola

   Camada aditiva sobre o backup v3: exportação seletiva e importação
   não-destrutiva (merge com remapeamento de IDs). Nenhuma função da
   rotina de Backup Completo é alterada; o desvio acontece apenas na
   bifurcação inicial de importarPrancha.
---------------------------------------------------------------------- */

/** @description Valor de packageType que identifica um pacote colaborativo. @type {string} */
const COLLAB_PACK_TYPE = "COLLAB_PACK";

/** @description Chave localStorage com metadados dos pacotes recebidos. @type {string} */
const COLLAB_PACKS_STORAGE_KEY = "talktoyou_collab_packs";

/** @description Modelo em memória da árvore de exportação (pastas/cards). @type {object|null} */
let collabExportModel = null;

/** @description IDs marcados na árvore de exportação. @type {Set<number>} */
let collabExportSelected = new Set();

/** @description IDs de pastas recolhidas na árvore de exportação. @type {Set<number>} */
let collabCollapsedIds = new Set();

/** @description Resolver pendente do modal de recebimento (confirma/cancela). @type {function|null} */
let collabReceiveResolver = null;

/**
 * @description Lê metadados dos pacotes colaborativos recebidos neste aparelho.
 * @returns {Array<object>} Lista de pacotes (vazia em qualquer falha de leitura).
 */
function getStoredCollabPacks() {
    try {
        const parsed = JSON.parse(localStorage.getItem(COLLAB_PACKS_STORAGE_KEY) || "[]");
        return Array.isArray(parsed) ? parsed : [];
    } catch (_error) {
        return [];
    }
}

/**
 * @description Persiste metadados dos pacotes colaborativos recebidos.
 * @param {Array<object>} packs - Lista completa de pacotes.
 * @returns {void}
 */
function saveStoredCollabPacks(packs) {
    try {
        localStorage.setItem(COLLAB_PACKS_STORAGE_KEY, JSON.stringify(packs));
    } catch (_error) {
        // Cota cheia não deve quebrar a importação já concluída.
    }
}

/**
 * @description Pacote cuja pasta raiz é o item informado (selo de origem).
 * @param {number|string} itemId - ID do item na prancha atual.
 * @returns {object|null}
 */
function findCollabPackByRootItemId(itemId) {
    return getStoredCollabPacks().find((pack) =>
        Array.isArray(pack.rootItemIds) &&
        pack.rootItemIds.some((id) => Number(id) === Number(itemId))
    ) || null;
}

/**
 * @description Conjunto de IDs pertencentes a um pacote (raízes + descendentes).
 * @param {object} pack - Metadados do pacote (rootItemIds atuais).
 * @param {Array<object>} allItems - Todos os itens do banco.
 * @returns {Set<number>}
 */
function collectCollabPackItemIds(pack, allItems) {
    const childrenByParent = new Map();
    (allItems || []).forEach((item) => {
        const parentId = item.parentId == null ? 0 : Number(item.parentId);
        if (!childrenByParent.has(parentId)) {
            childrenByParent.set(parentId, []);
        }
        childrenByParent.get(parentId).push(Number(item.id));
    });

    const result = new Set();
    const queue = (pack.rootItemIds || []).map((id) => Number(id));
    while (queue.length > 0) {
        const current = queue.shift();
        if (result.has(current)) {
            continue;
        }
        result.add(current);
        (childrenByParent.get(current) || []).forEach((childId) => queue.push(childId));
    }
    return result;
}

/**
 * @description Localiza o pacote ao qual um item qualquer pertence.
 * @param {number|string} itemId - ID do item.
 * @returns {Promise<object|null>}
 */
async function findCollabPackForItemId(itemId) {
    const packs = getStoredCollabPacks();
    if (packs.length === 0) {
        return null;
    }
    const allItems = await db.items.toArray();
    for (const pack of packs) {
        if (collectCollabPackItemIds(pack, allItems).has(Number(itemId))) {
            return pack;
        }
    }
    return null;
}

/**
 * @description Monta modelo hierárquico (nós + filhos) para a árvore de exportação.
 * @param {Array<object>} items - Itens do banco.
 * @returns {{ nodes: Map<number, object>, rootIds: Array<number> }}
 */
function buildCollabTreeModel(items) {
    const nodes = new Map();
    (items || []).forEach((item) => {
        nodes.set(Number(item.id), { item, childIds: [] });
    });

    const rootIds = [];
    (items || []).forEach((item) => {
        const parentId = item.parentId == null ? 0 : Number(item.parentId);
        if (parentId !== 0 && nodes.has(parentId)) {
            nodes.get(parentId).childIds.push(Number(item.id));
        } else {
            rootIds.push(Number(item.id));
        }
    });

    return { nodes, rootIds };
}

/**
 * @description IDs de um nó e de todos os seus descendentes (inclui o próprio).
 * @param {object} model - Modelo de buildCollabTreeModel.
 * @param {number} id - Nó inicial.
 * @returns {Array<number>}
 */
function collectCollabDescendantIds(model, id) {
    const result = [];
    const stack = [Number(id)];
    while (stack.length > 0) {
        const current = stack.pop();
        result.push(current);
        const node = model.nodes.get(current);
        if (node) {
            node.childIds.forEach((childId) => stack.push(childId));
        }
    }
    return result;
}

/**
 * @description Marca/desmarca um nó e toda a sua subárvore (tri-state, parte 1).
 * @param {object} model - Modelo da árvore.
 * @param {Set<number>} selected - Conjunto de IDs marcados (mutado).
 * @param {number} id - Nó clicado.
 * @param {boolean} checked - Novo estado.
 * @returns {void}
 */
function applyCollabSelection(model, selected, id, checked) {
    collectCollabDescendantIds(model, id).forEach((descendantId) => {
        if (checked) {
            selected.add(descendantId);
        } else {
            selected.delete(descendantId);
        }
    });
}

/**
 * @description Estado tri-state do checkbox de uma pasta (tri-state, parte 2).
 * @param {object} model - Modelo da árvore.
 * @param {Set<number>} selected - IDs marcados.
 * @param {number} folderId - Pasta avaliada.
 * @returns {"checked"|"unchecked"|"indeterminate"}
 */
function getCollabFolderCheckState(model, selected, folderId) {
    const descendants = collectCollabDescendantIds(model, folderId).slice(1);
    if (descendants.length === 0) {
        return selected.has(Number(folderId)) ? "checked" : "unchecked";
    }
    const selectedCount = descendants.filter((id) => selected.has(id)).length;
    if (selectedCount === 0) {
        return selected.has(Number(folderId)) ? "checked" : "unchecked";
    }
    if (selectedCount === descendants.length) {
        return "checked";
    }
    return "indeterminate";
}

/**
 * @description Itens efetivamente exportados: marcados + pastas indeterminadas
 * como contêineres dos filhos marcados, em ordem pai-antes-dos-filhos.
 * @param {object} model - Modelo da árvore.
 * @param {Set<number>} selected - IDs marcados.
 * @returns {Array<object>} Itens do banco a serializar.
 */
function collectCollabExportItems(model, selected) {
    const result = [];
    const visit = (id) => {
        const node = model.nodes.get(Number(id));
        if (!node) {
            return;
        }
        const state = node.item.type === "folder"
            ? getCollabFolderCheckState(model, selected, id)
            : (selected.has(Number(id)) ? "checked" : "unchecked");
        if (selected.has(Number(id)) || state === "indeterminate") {
            result.push(node.item);
        }
        node.childIds.forEach(visit);
    };
    model.rootIds.forEach(visit);
    return result;
}

/**
 * @description Slug seguro para nome de arquivo (sem acentos nem espaços).
 * @param {string} text - Texto livre (autor/instituição).
 * @returns {string}
 */
function sanitizeCollabFileSlug(text) {
    const slug = String(text || "")
        .normalize("NFD")
        .replace(/[̀-ͯ]/g, "")
        .toLowerCase()
        .replace(/[^a-z0-9]+/g, "-")
        .replace(/^-+|-+$/g, "");
    return slug || "pacote";
}

/**
 * @description Envelope COLLAB_PACK v3 a partir de itens já preparados (mídia base64).
 * @param {object} meta - originRole, authorName, institutionOrSpecialty, clinicalOrPedagogicalNotes.
 * @param {Array<object>} preparedItems - Saída de prepararItensParaBackup.
 * @returns {object} Pacote serializável.
 */
function buildCollabPackEnvelope(meta, preparedItems) {
    return {
        app: "TalkToYou",
        version: BACKUP_FORMAT_VERSION,
        packageType: COLLAB_PACK_TYPE,
        originRole: meta.originRole === "school" ? "school" : "therapist",
        authorName: String(meta.authorName || "").trim(),
        institutionOrSpecialty: String(meta.institutionOrSpecialty || "").trim(),
        clinicalOrPedagogicalNotes: String(meta.clinicalOrPedagogicalNotes || "").trim(),
        exportedAt: new Date().toISOString(),
        language: window.TalkToYouI18n ? TalkToYouI18n.getCurrentLanguage() : "pt-BR",
        appVersion: APP_RUNTIME_VERSION,
        items: preparedItems
    };
}

/**
 * @description Validação rigorosa e dedicada do COLLAB_PACK (não altera a do Backup Completo).
 * Rejeita tipos inválidos, IDs duplicados, pai que não é pasta e ciclos de hierarquia.
 * Pai fora do pacote é aceito e vira raiz na importação (seleção parcial de subárvore).
 * @param {*} parsed - JSON já parseado.
 * @returns {{ ok: boolean, error?: string, items?: Array<object> }}
 */
function validateCollabPackStructure(parsed) {
    if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) {
        return { ok: false, error: "envelope" };
    }
    if (parsed.app !== "TalkToYou" || parsed.version !== BACKUP_FORMAT_VERSION || parsed.packageType !== COLLAB_PACK_TYPE) {
        return { ok: false, error: "envelope" };
    }
    if (parsed.originRole !== "therapist" && parsed.originRole !== "school") {
        return { ok: false, error: "originRole" };
    }
    if (typeof parsed.authorName !== "string" || !parsed.authorName.trim() || parsed.authorName.length > 200) {
        return { ok: false, error: "authorName" };
    }
    if (parsed.institutionOrSpecialty != null && (typeof parsed.institutionOrSpecialty !== "string" || parsed.institutionOrSpecialty.length > 300)) {
        return { ok: false, error: "institutionOrSpecialty" };
    }
    if (parsed.clinicalOrPedagogicalNotes != null && (typeof parsed.clinicalOrPedagogicalNotes !== "string" || parsed.clinicalOrPedagogicalNotes.length > 5000)) {
        return { ok: false, error: "clinicalOrPedagogicalNotes" };
    }
    if (!Array.isArray(parsed.items) || parsed.items.length === 0 || parsed.items.length > BACKUP_MAX_ITEMS) {
        return { ok: false, error: "count" };
    }

    for (let i = 0; i < parsed.items.length; i++) {
        const itemCheck = validateBackupItem(parsed.items[i], i);
        if (!itemCheck.ok) {
            return { ok: false, error: itemCheck.error || "item" };
        }
    }

    const itemsById = new Map();
    for (let i = 0; i < parsed.items.length; i++) {
        const numericId = Number(parsed.items[i].id);
        if (itemsById.has(numericId)) {
            return { ok: false, error: `item[${i}].duplicateId` };
        }
        itemsById.set(numericId, parsed.items[i]);
    }

    for (let i = 0; i < parsed.items.length; i++) {
        const parentId = parsed.items[i].parentId == null ? 0 : Number(parsed.items[i].parentId);
        if (parentId !== 0 && itemsById.has(parentId) && itemsById.get(parentId).type !== "folder") {
            return { ok: false, error: `item[${i}].parentId` };
        }
        // Detecção de ciclo: sobe a cadeia de pais dentro do pacote.
        const visited = new Set([Number(parsed.items[i].id)]);
        let cursor = parentId;
        while (cursor !== 0 && itemsById.has(cursor)) {
            if (visited.has(cursor)) {
                return { ok: false, error: `item[${i}].cycle` };
            }
            visited.add(cursor);
            const parent = itemsById.get(cursor);
            cursor = parent.parentId == null ? 0 : Number(parent.parentId);
        }
    }

    return { ok: true, items: parsed.items };
}

/**
 * @description Remapeamento puro de IDs do pacote para IDs livres da prancha atual.
 * @param {Array<object>} items - Itens normalizados do pacote.
 * @param {number} maxId - Maior id existente no IndexedDB.
 * @returns {{ idMap: Map<number, number>, items: Array<object>, rootNewIds: Array<number> }}
 */
function buildCollabIdRemap(items, maxId) {
    const idMap = new Map();
    let nextId = Math.max(0, Number(maxId) || 0);
    (items || []).forEach((item) => {
        nextId += 1;
        idMap.set(Number(item.id), nextId);
    });

    const rootNewIds = [];
    const remapped = (items || []).map((item) => {
        const clone = { ...item };
        clone.id = idMap.get(Number(item.id));
        const parentId = item.parentId == null ? 0 : Number(item.parentId);
        clone.parentId = parentId !== 0 && idMap.has(parentId) ? idMap.get(parentId) : 0;
        if (clone.parentId === 0) {
            rootNewIds.push(clone.id);
        }
        return clone;
    });

    return { idMap, items: remapped, rootNewIds };
}

/**
 * @description Filtro puro de escopo do Aprender (ids permitidos ou null = prancha toda).
 * @param {Array<object>} items - Cards candidatos.
 * @param {Set<number>|null} scopeIds - IDs do pacote ou null.
 * @returns {Array<object>}
 */
function filterItemsByCollabScope(items, scopeIds) {
    if (!scopeIds) {
        return items;
    }
    return (items || []).filter((item) => scopeIds.has(Number(item.id)));
}

/**
 * @description Atualiza rótulos do formulário conforme o perfil emissor escolhido.
 * @returns {void}
 */
function updateCollabRoleLabels() {
    const role = document.querySelector('input[name="collab-role"]:checked');
    const isSchool = role && role.value === "school";
    const setLabel = (id, key) => {
        const element = document.getElementById(id);
        if (element) {
            element.textContent = getText(key);
        }
    };
    setLabel("collab-author-label", isSchool ? "collab.authorSchool" : "collab.authorTherapist");
    setLabel("collab-institution-label", isSchool ? "collab.institutionSchool" : "collab.institutionTherapist");
    setLabel("collab-notes-label", isSchool ? "collab.notesSchool" : "collab.notesTherapist");
}

/**
 * @description Atualiza o contador "X pastas e Y cards selecionados".
 * @returns {void}
 */
function updateCollabSelectionCount() {
    const counter = document.getElementById("collab-selection-count");
    if (!counter || !collabExportModel) {
        return;
    }
    const exportItems = collectCollabExportItems(collabExportModel, collabExportSelected);
    const folders = exportItems.filter((item) => item.type === "folder").length;
    counter.textContent = getText("collab.selectionCount")
        .replace("{folders}", String(folders))
        .replace("{cards}", String(exportItems.length - folders));
}

/**
 * @description Renderiza a árvore hierárquica de checkboxes do modal de exportação.
 * @returns {void}
 */
function renderCollabExportTree() {
    const container = document.getElementById("collab-tree");
    if (!container || !collabExportModel) {
        return;
    }
    container.innerHTML = "";

    const buildList = (ids) => {
        const list = document.createElement("ul");
        ids.forEach((id) => {
            const node = collabExportModel.nodes.get(Number(id));
            if (!node) {
                return;
            }
            const row = document.createElement("li");
            const line = document.createElement("div");
            line.className = "collab-tree-row";

            const hasChildren = node.childIds.length > 0;
            const toggle = document.createElement("button");
            toggle.type = "button";
            toggle.className = `collab-tree-toggle${hasChildren ? "" : " is-empty"}`;
            toggle.textContent = collabCollapsedIds.has(Number(id)) ? "▸" : "▾";
            toggle.setAttribute("aria-label", getDisplayLabel(node.item));
            toggle.addEventListener("click", () => {
                if (collabCollapsedIds.has(Number(id))) {
                    collabCollapsedIds.delete(Number(id));
                } else {
                    collabCollapsedIds.add(Number(id));
                }
                renderCollabExportTree();
            });

            const checkbox = document.createElement("input");
            checkbox.type = "checkbox";
            checkbox.checked = collabExportSelected.has(Number(id));
            if (node.item.type === "folder") {
                checkbox.indeterminate = getCollabFolderCheckState(collabExportModel, collabExportSelected, id) === "indeterminate";
                if (checkbox.indeterminate) {
                    checkbox.checked = false;
                }
            }
            checkbox.setAttribute("aria-label", getDisplayLabel(node.item));
            checkbox.addEventListener("change", () => {
                applyCollabSelection(collabExportModel, collabExportSelected, id, checkbox.checked);
                renderCollabExportTree();
            });

            const text = document.createElement("span");
            text.textContent = `${node.item.type === "folder" ? "📁 " : ""}${getDisplayLabel(node.item)}`;

            line.appendChild(toggle);
            line.appendChild(checkbox);
            line.appendChild(text);
            row.appendChild(line);

            if (hasChildren && !collabCollapsedIds.has(Number(id))) {
                row.appendChild(buildList(node.childIds));
            }
            list.appendChild(row);
        });
        return list;
    };

    container.appendChild(buildList(collabExportModel.rootIds));
    updateCollabSelectionCount();
}

/**
 * @description Marca todos os itens na árvore de exportação.
 * @returns {void}
 */
function selectAllCollabExportItems() {
    if (!collabExportModel) {
        return;
    }
    collabExportModel.nodes.forEach((_node, id) => collabExportSelected.add(id));
    renderCollabExportTree();
}

/**
 * @description Limpa a seleção da árvore de exportação.
 * @returns {void}
 */
function clearCollabExportSelection() {
    collabExportSelected = new Set();
    renderCollabExportTree();
}

/**
 * @description Abre o modal de exportação seletiva com a árvore atual do banco.
 * @returns {Promise<void>}
 */
async function openCollabExportModal() {
    lastFocusedElement = document.activeElement;
    closeModals();

    const menu = document.getElementById("side-menu");
    if (menu && menu.classList.contains("open")) {
        toggleMenu();
    }

    const items = await db.items.toArray();
    collabExportModel = buildCollabTreeModel(items);
    collabExportSelected = new Set();
    collabCollapsedIds = new Set();
    updateCollabRoleLabels();
    renderCollabExportTree();
    showModal("collab-export-modal", "collab-author");
}

/**
 * @description Gera e baixa o arquivo COLLAB_PACK (.json) com a seleção atual.
 * Mídia customizada (imagem data: e audioBlob em base64) vai embutida no pacote.
 * @returns {Promise<void>}
 */
async function exportCollabPack() {
    try {
        const roleElement = document.querySelector('input[name="collab-role"]:checked');
        const originRole = roleElement && roleElement.value === "school" ? "school" : "therapist";
        const authorName = (document.getElementById("collab-author")?.value || "").trim();
        const institutionOrSpecialty = (document.getElementById("collab-institution")?.value || "").trim();
        const notes = (document.getElementById("collab-notes")?.value || "").trim();

        if (!authorName) {
            alert(getText("collab.authorRequired"));
            return;
        }

        const selectedItems = collabExportModel
            ? collectCollabExportItems(collabExportModel, collabExportSelected)
            : [];
        if (selectedItems.length === 0) {
            alert(getText("collab.selectionRequired"));
            return;
        }

        const preparedItems = await prepararItensParaBackup(selectedItems);
        const payload = buildCollabPackEnvelope({
            originRole,
            authorName,
            institutionOrSpecialty,
            clinicalOrPedagogicalNotes: notes
        }, preparedItems);

        const json = JSON.stringify(payload, null, 2);
        const blob = new Blob([json], { type: "application/json" });
        const url = URL.createObjectURL(blob);
        const anchor = document.createElement("a");
        const date = new Date().toISOString().slice(0, 10);
        const prefix = originRole === "school" ? "talktoyou-escola" : "talktoyou-pacote";
        anchor.href = url;
        anchor.download = `${prefix}-${sanitizeCollabFileSlug(authorName)}-${date}.json`;
        anchor.click();
        URL.revokeObjectURL(url);

        closeModals();
    } catch (error) {
        console.error("Erro ao exportar pacote colaborativo:", error);
        alert(getText("messages.backupExportError"));
    }
}

/**
 * @description Resolve (confirma/cancela) o modal de recebimento pendente.
 * @param {boolean} confirmed - Escolha da família.
 * @returns {void}
 */
function resolveCollabReceiveModal(confirmed) {
    closeModals();
    if (typeof collabReceiveResolver === "function") {
        const resolve = collabReceiveResolver;
        collabReceiveResolver = null;
        resolve(confirmed);
    }
}

/**
 * @description Exibe o resumo do pacote recebido e aguarda a confirmação da família.
 * @param {object} parsed - Pacote COLLAB_PACK validado.
 * @param {{ folders: number, cards: number, audios: number }} counts - Contagens.
 * @returns {Promise<boolean>}
 */
function showCollabReceiveModal(parsed, counts) {
    if (typeof collabReceiveResolver === "function") {
        collabReceiveResolver(false);
    }

    const isSchool = parsed.originRole === "school";
    const badge = document.getElementById("collab-receive-badge");
    if (badge) {
        badge.textContent = getText(isSchool ? "collab.badgeSchool" : "collab.badgeTherapist");
        badge.className = `collab-receive-badge${isSchool ? " is-school" : ""}`;
    }
    const from = document.getElementById("collab-receive-from");
    if (from) {
        from.textContent = getText("collab.receiveFrom")
            .replace("{author}", String(parsed.authorName || ""))
            .replace("{institution}", String(parsed.institutionOrSpecialty || ""));
    }
    const notesElement = document.getElementById("collab-receive-notes");
    if (notesElement) {
        notesElement.textContent = String(parsed.clinicalOrPedagogicalNotes || "").trim()
            || getText("collab.noNotes");
    }
    const countsElement = document.getElementById("collab-receive-counts");
    if (countsElement) {
        countsElement.textContent = getText("collab.receiveCounts")
            .replace("{folders}", String(counts.folders))
            .replace("{cards}", String(counts.cards))
            .replace("{audios}", String(counts.audios));
    }

    showModal("collab-receive-modal", "btn-collab-receive-confirm");

    return new Promise((resolve) => {
        collabReceiveResolver = resolve;
    });
}

/**
 * @description Importação não-destrutiva (merge) de um COLLAB_PACK:
 * valida, confirma com a família, remapeia IDs e insere via bulkAdd sem clear().
 * Itens atuais da prancha são preservados integralmente.
 * @param {object} parsed - JSON COLLAB_PACK já parseado.
 * @returns {Promise<void>}
 */
async function importCollabPack(parsed) {
    const validation = validateCollabPackStructure(parsed);
    if (!validation.ok) {
        alert(getText("collab.importInvalid"));
        return;
    }

    const normalized = normalizeBackupItems(validation.items);
    const counts = {
        folders: normalized.items.filter((item) => item.type === "folder").length,
        cards: normalized.items.filter((item) => item.type !== "folder").length,
        audios: normalized.items.filter((item) => item.audioBlobBase64).length
    };

    const confirmed = await showCollabReceiveModal(parsed, counts);
    if (!confirmed) {
        return;
    }

    try {
        const existingItems = await db.items.toArray();
        const maxId = existingItems.reduce((max, item) => Math.max(max, Number(item.id) || 0), 0);
        const remapped = buildCollabIdRemap(normalized.items, maxId);
        const restoredItems = restaurarItensDoBackup(remapped.items);

        await db.transaction("rw", db.items, async () => {
            await db.items.bulkAdd(restoredItems);
        });

        const packs = getStoredCollabPacks();
        packs.push({
            id: `collab-${Date.now()}`,
            packageType: COLLAB_PACK_TYPE,
            originRole: parsed.originRole,
            authorName: String(parsed.authorName || "").trim(),
            institutionOrSpecialty: String(parsed.institutionOrSpecialty || "").trim(),
            clinicalOrPedagogicalNotes: String(parsed.clinicalOrPedagogicalNotes || ""),
            exportedAt: typeof parsed.exportedAt === "string" ? parsed.exportedAt : null,
            importedAt: new Date().toISOString(),
            rootItemIds: remapped.rootNewIds,
            itemCount: restoredItems.length
        });
        saveStoredCollabPacks(packs);

        alert(getText("collab.importSuccess").replace("{count}", String(restoredItems.length)));
        await loadBoard(0);
    } catch (error) {
        console.error("Erro ao importar pacote colaborativo:", error);
        if (window.TalkToYouTelemetry && typeof TalkToYouTelemetry.captureError === "function") {
            TalkToYouTelemetry.captureError("Dexie", error, { event: "COLLAB_IMPORT_FAILED" });
        }
        alert(getText("collab.importInvalid"));
    }
}

/**
 * @description Botão "Orientações do pacote" no cabeçalho da pasta atual, quando
 * a pasta pertence a um pacote colaborativo recebido.
 * @param {number} parentId - Pasta exibida (0 = raiz, sem botão).
 * @returns {Promise<void>}
 */
async function updateCollabNotesButton(parentId) {
    const existing = document.getElementById("collab-notes-btn");
    if (existing) {
        existing.remove();
    }
    if (!parentId) {
        return;
    }

    const pack = await findCollabPackForItemId(parentId);
    if (!pack) {
        return;
    }

    const pathText = document.getElementById("path-text");
    if (!pathText || !pathText.parentNode) {
        return;
    }

    const button = document.createElement("button");
    button.type = "button";
    button.id = "collab-notes-btn";
    button.className = "collab-notes-btn";
    button.textContent = getText("collab.viewNotes");
    button.addEventListener("click", () => openCollabNotesModal(pack));
    pathText.parentNode.insertBefore(button, pathText.nextSibling);
}

/**
 * @description Abre o modal com remetente e orientações do pacote recebido.
 * @param {object} pack - Metadados do pacote.
 * @returns {void}
 */
function openCollabNotesModal(pack) {
    const from = document.getElementById("collab-notes-from");
    if (from) {
        from.textContent = `${pack.originRole === "school" ? "🏫" : "🩺"} ${pack.authorName || ""} · ${pack.institutionOrSpecialty || ""}`;
    }
    const text = document.getElementById("collab-notes-text");
    if (text) {
        text.textContent = String(pack.clinicalOrPedagogicalNotes || "").trim() || getText("collab.noNotes");
    }
    showModal("collab-notes-modal");
}

/* ----------------------------------------------------------------------
   10.2 PERFIS DE USO E ABAS DE CONTEXTO (v1.4.0)

   Camada de organização da área de trabalho sobre a mesma prancha:
   o perfil (family/therapist/school) define a aba inicial e destaca as
   ações do contexto; as abas filtram apenas a RAIZ exibida. Nenhum item
   é apagado, movido ou alterado no IndexedDB ao alternar perfil ou aba.
---------------------------------------------------------------------- */

/** @description Chave localStorage do perfil de uso do dispositivo. @type {string} */
const WORKSPACE_PROFILE_STORAGE_KEY = "talktoyou_workspace_profile";

/** @description Perfil ativo (family | therapist | school). @type {string} */
let workspaceProfile = "family";

/** @description Aba de contexto ativa na raiz (home | therapy | school). @type {string} */
let activeContextTab = "home";

/**
 * @description Normaliza o perfil lido do armazenamento (padrão: family).
 * @param {*} value - Valor bruto persistido.
 * @returns {"family"|"therapist"|"school"}
 */
function normalizeWorkspaceProfile(value) {
    return value === "therapist" || value === "school" ? value : "family";
}

/**
 * @description Aba de contexto inicial de cada perfil de uso.
 * @param {string} profile - Perfil normalizado.
 * @returns {"all"|"therapy"|"school"}
 */
function getDefaultContextTabForProfile(profile) {
    if (profile === "therapist") return "therapy";
    if (profile === "school") return "school";
    return "home";
}

/**
 * @description Contexto do pacote dono de um item raiz (null se for item da casa).
 * Traduz o originRole do pacote (therapist/school) para o contexto da aba (therapy/school).
 * @param {number|string} itemId - ID do item raiz.
 * @param {Array<object>} packs - Metadados COLLAB_PACK.
 * @returns {"therapy"|"school"|null}
 */
function getPackRoleForRootItemId(itemId, packs) {
    const pack = (packs || []).find((candidate) =>
        Array.isArray(candidate.rootItemIds) &&
        candidate.rootItemIds.some((id) => Number(id) === Number(itemId))
    );
    if (!pack) return null;
    return pack.originRole === "school" ? "school" : "therapy";
}

/** @description Chave localStorage das pastas raiz criadas em cada contexto profissional. @type {string} */
const CONTEXT_ROOTS_STORAGE_KEY = "talktoyou_context_roots";

/**
 * @description Lê o registro de pastas raiz por contexto (criadas nos perfis
 * Terapeuta/Escola). Complementa os pacotes COLLAB_PACK recebidos.
 * @returns {{ therapy: Array<number>, school: Array<number> }}
 */
function getStoredContextRoots() {
    try {
        const parsed = JSON.parse(localStorage.getItem(CONTEXT_ROOTS_STORAGE_KEY) || "{}");
        const sanitize = (list) => Array.isArray(list)
            ? [...new Set(list.map(Number).filter((id) => Number.isFinite(id) && id > 0))]
            : [];
        return {
            therapy: sanitize(parsed && parsed.therapy),
            school: sanitize(parsed && parsed.school)
        };
    } catch (_error) {
        return { therapy: [], school: [] };
    }
}

/**
 * @description Persiste o registro de pastas raiz por contexto.
 * @param {{ therapy: Array<number>, school: Array<number> }} roots - Registro completo.
 * @returns {void}
 */
function saveStoredContextRoots(roots) {
    try {
        localStorage.setItem(CONTEXT_ROOTS_STORAGE_KEY, JSON.stringify(roots));
    } catch (_error) {
        // Cota cheia não deve quebrar a criação do item já salvo.
    }
}

/**
 * @description Registra uma pasta raiz recém-criada no contexto informado.
 * @param {string} context - therapy | school.
 * @param {number|string} itemId - ID criado no IndexedDB.
 * @returns {void}
 */
function registerContextRoot(context, itemId) {
    if (context !== "therapy" && context !== "school") return;
    const numericId = Number(itemId);
    if (!Number.isFinite(numericId) || numericId <= 0) return;
    const roots = getStoredContextRoots();
    if (!roots[context].includes(numericId)) {
        roots[context].push(numericId);
        saveStoredContextRoots(roots);
    }
}

/**
 * @description Registra item raiz no contexto do perfil ativo (profissional).
 * No perfil Família, nada é registrado: o item pertence a Em Casa.
 * @param {number|string} itemId - ID criado no IndexedDB.
 * @returns {void}
 */
function registerContextRootForCurrentProfile(itemId) {
    if (workspaceProfile === "therapist") {
        registerContextRoot("therapy", itemId);
    } else if (workspaceProfile === "school") {
        registerContextRoot("school", itemId);
    }
}

/**
 * @description Remove um ID do registro de contextos (ex.: pasta excluída).
 * @param {number|string} itemId - ID removido do IndexedDB.
 * @returns {void}
 */
function unregisterContextRoot(itemId) {
    const numericId = Number(itemId);
    const roots = getStoredContextRoots();
    roots.therapy = roots.therapy.filter((id) => id !== numericId);
    roots.school = roots.school.filter((id) => id !== numericId);
    saveStoredContextRoots(roots);
}

/**
 * @description Contexto de um item da raiz: home (casa), therapy ou school.
 * Vale o registro de criação no perfil (talktoyou_context_roots) ou o pacote
 * COLLAB_PACK dono da raiz; todo o restante pertence a Em Casa (retrocompatível).
 * @param {object} item - Item com parentId 0.
 * @param {Array<object>} packs - Metadados COLLAB_PACK.
 * @param {object} [contextRoots] - Registro de getStoredContextRoots.
 * @returns {"home"|"therapy"|"school"}
 */
function classifyRootItemContext(item, packs, contextRoots) {
    const itemId = Number(item && item.id);
    const roots = contextRoots || getStoredContextRoots();
    if ((roots.therapy || []).includes(itemId)) return "therapy";
    if ((roots.school || []).includes(itemId)) return "school";
    return getPackRoleForRootItemId(itemId, packs) || "home";
}

/**
 * @description Filtra os itens da raiz por um contexto (puro, isolamento estrito).
 * @param {Array<object>} rootItems - Itens com parentId 0.
 * @param {Array<object>} packs - Metadados COLLAB_PACK.
 * @param {string} filter - home | therapy | school.
 * @param {object} [contextRoots] - Registro de getStoredContextRoots.
 * @returns {Array<object>} Somente os itens do contexto pedido.
 */
function filterRootItemsByContext(rootItems, packs, filter, contextRoots) {
    const items = Array.isArray(rootItems) ? rootItems : [];
    const effective = ["home", "therapy", "school"].includes(filter) ? filter : "home";
    const roots = contextRoots || getStoredContextRoots();
    return items.filter((item) => classifyRootItemContext(item, packs, roots) === effective);
}

/**
 * @description Contagem de itens raiz por contexto (puro).
 * @param {Array<object>} rootItems - Itens com parentId 0.
 * @param {Array<object>} packs - Metadados COLLAB_PACK.
 * @param {object} [contextRoots] - Registro de getStoredContextRoots.
 * @returns {{ home: number, therapy: number, school: number }}
 */
function getContextTabCounts(rootItems, packs, contextRoots) {
    const items = Array.isArray(rootItems) ? rootItems : [];
    const roots = contextRoots || getStoredContextRoots();
    const counts = { home: 0, therapy: 0, school: 0 };
    items.forEach((item) => {
        counts[classifyRootItemContext(item, packs, roots)] += 1;
    });
    return counts;
}

/**
 * @description Abas de contexto visíveis para o perfil (isolamento estrito):
 * perfis profissionais não têm barra de abas; a Família só vê a barra quando
 * existe algum item de terapia ou escola, e só com as abas que têm itens.
 * @param {string} profile - Perfil ativo.
 * @param {{ home: number, therapy: number, school: number }} counts - Contagens.
 * @returns {Array<string>} IDs das abas visíveis (vazio = barra oculta).
 */
function getVisibleContextTabs(profile, counts) {
    if (profile !== "family") return [];
    const safeCounts = counts || {};
    const hasTherapy = (safeCounts.therapy || 0) > 0;
    const hasSchool = (safeCounts.school || 0) > 0;
    if (!hasTherapy && !hasSchool) return [];
    const tabs = ["home"];
    if (hasTherapy) tabs.push("therapy");
    if (hasSchool) tabs.push("school");
    return tabs;
}

/**
 * @description Contexto efetivamente exibido na raiz para o perfil ativo.
 * @param {string} profile - Perfil ativo.
 * @param {string} activeTab - Aba escolhida pela Família.
 * @param {object} counts - Contagens de getContextTabCounts.
 * @returns {"home"|"therapy"|"school"}
 */
function resolveEffectiveContextTab(profile, activeTab, counts) {
    if (profile === "therapist") return "therapy";
    if (profile === "school") return "school";
    return getVisibleContextTabs(profile, counts).includes(activeTab) ? activeTab : "home";
}

/**
 * @description Carrega o perfil persistido e define a aba inicial correspondente.
 * @returns {void}
 */
function loadWorkspaceProfile() {
    try {
        workspaceProfile = normalizeWorkspaceProfile(localStorage.getItem(WORKSPACE_PROFILE_STORAGE_KEY));
    } catch (_error) {
        workspaceProfile = "family";
    }
    activeContextTab = getDefaultContextTabForProfile(workspaceProfile);
    renderWorkspaceProfileUI();
}

/**
 * @description Alterna o perfil de uso: persiste, foca a aba do contexto e
 * volta para a raiz. Apenas reorganiza a visão — nenhum dado é apagado.
 * @param {string} profile - family | therapist | school.
 * @returns {void}
 */
function setWorkspaceProfile(profile) {
    workspaceProfile = normalizeWorkspaceProfile(profile);
    try {
        localStorage.setItem(WORKSPACE_PROFILE_STORAGE_KEY, workspaceProfile);
    } catch (_error) {
        // Sem persistência disponível, o perfil vale só para esta sessão.
    }
    activeContextTab = getDefaultContextTabForProfile(workspaceProfile);
    renderWorkspaceProfileUI();
    loadBoard(0);
}

/**
 * @description Sincroniza seletor de perfil, atributo do body e ação rápida.
 * @returns {void}
 */
function renderWorkspaceProfileUI() {
    document.querySelectorAll(".profile-option").forEach((button) => {
        const isActive = button.dataset.profile === workspaceProfile;
        button.setAttribute("aria-pressed", String(isActive));
        button.classList.toggle("is-active", isActive);
    });
    if (document.body) {
        document.body.dataset.profile = workspaceProfile;
    }
    const actions = document.getElementById("workspace-actions");
    if (actions) {
        const isProfessional = workspaceProfile !== "family";
        const atRoot = currentParentId === 0 && !isLearningScreen;
        actions.hidden = !isProfessional;

        const newItemButton = document.getElementById("workspace-new-item");
        if (newItemButton) {
            newItemButton.hidden = !atRoot;
            newItemButton.textContent = getText(workspaceProfile === "school"
                ? "workspace.newStudent"
                : "workspace.newPatient");
        }

        const quickExport = document.getElementById("workspace-quick-export");
        if (quickExport) {
            quickExport.hidden = !atRoot;
            quickExport.textContent = getText(workspaceProfile === "school"
                ? "workspace.quickExportSchool"
                : "workspace.quickExport");
        }

        const preloadButton = document.getElementById("workspace-preload");
        if (preloadButton) {
            preloadButton.hidden = isLearningScreen;
            preloadButton.textContent = getText("workspace.preload");
        }
    }
}

/**
 * @description Abre o modal de criação já configurado como Pasta (pasta individual/aluno).
 * @returns {Promise<void>}
 */
async function openNewContextItemModal() {
    await openModal("add");
    const typeSelect = document.getElementById("item-type");
    if (typeSelect) {
        typeSelect.value = "folder";
        updateItemTypeFormVisibility();
    }
    const labelInput = document.getElementById("item-label");
    if (labelInput) {
        labelInput.focus();
    }
}

/**
 * @description Modelo inicial enxuto para Terapeuta/Escola (pastas temáticas
 * com cards essenciais e systemKeys oficiais, editável livremente depois).
 * @returns {Array<{ label: string, systemKey: string, composeMode: boolean, cards: Array<{ label: string, systemKey: string }> }>}
 */
function buildPreloadTemplate() {
    const group = (labelKey, systemKey, composeMode, cards) => ({
        label: getText(labelKey),
        systemKey,
        composeMode,
        cards: cards.map(([cardKey, cardSystemKey]) => ({
            label: getText(cardKey),
            systemKey: cardSystemKey
        }))
    });

    return [
        group("preload.groupWant", "want", true, [
            ["preload.cardWater", "water"],
            ["preload.cardEat", "want_comer"],
            ["preload.cardBathroom", "bathroom"],
            ["preload.cardHelp", "help"]
        ]),
        group("preload.groupFeelings", "feelings", false, [
            ["preload.cardHappy", "happy"],
            ["preload.cardSad", "sad"],
            ["preload.cardPain", "pain"],
            ["preload.cardTired", "feelings_cansado"]
        ]),
        group("preload.groupActivities", "routine", false, [
            ["preload.cardPlay", "want_brincar"],
            ["preload.cardStudy", "school"],
            ["preload.cardRest", "want_sleep"]
        ])
    ];
}

/**
 * @description Insere o modelo inicial dentro da pasta alvo.
 * @param {number} targetParentId - Pasta que receberá as pastas temáticas.
 * @returns {Promise<number>} Quantidade de itens criados.
 */
async function insertPreloadTemplate(targetParentId) {
    const template = buildPreloadTemplate();
    let createdCount = 0;

    for (const group of template) {
        const folderId = await db.items.add({
            label: group.label,
            type: "folder",
            parentId: targetParentId,
            image: getPlaceholderImage(group.label, group.systemKey),
            systemKey: group.systemKey,
            composeMode: group.composeMode === true,
            alarmTime: "",
            telephone: ""
        });
        createdCount++;

        for (const card of group.cards) {
            await db.items.add({
                label: card.label,
                type: "card",
                parentId: folderId,
                image: getPlaceholderImage(card.label, card.systemKey),
                systemKey: card.systemKey,
                alarmTime: "",
                telephone: ""
            });
            createdCount++;
        }
    }

    return createdCount;
}

/**
 * @description Ação ⚡ Modelo Inicial: confirma, insere na pasta atual ou cria
 * uma pasta modelo registrada no contexto ativo quando acionada na raiz.
 * @returns {Promise<void>}
 */
async function generatePreloadTemplate() {
    if (!confirm(getText("workspace.preloadConfirm"))) return;

    try {
        let targetParentId = currentParentId;

        if (targetParentId === 0) {
            const modelLabel = getText("workspace.modelFolder");
            targetParentId = await db.items.add({
                label: modelLabel,
                type: "folder",
                parentId: 0,
                image: getPlaceholderImage(modelLabel),
                composeMode: false,
                alarmTime: "",
                telephone: ""
            });
            registerContextRootForCurrentProfile(targetParentId);
        }

        const createdCount = await insertPreloadTemplate(targetParentId);
        showAppToast(getText("workspace.preloadDone").replace("{count}", String(createdCount)));
        await loadBoard(currentParentId);
    } catch (error) {
        console.error("Erro ao gerar modelo inicial:", error);
        alert(getText("messages.saveError"));
    }
}

/**
 * @description Estado vazio contextual da grade (mensagem + ações opcionais).
 * @param {HTMLElement} grid - Grade da prancha.
 * @param {{ message: string, primaryLabel?: string, onPrimary?: function, secondaryLabel?: string, onSecondary?: function }} options - Conteúdo e ações.
 * @returns {void}
 */
function renderBoardEmptyState(grid, options) {
    grid.innerHTML = "";

    const emptyState = document.createElement("div");
    emptyState.className = "context-empty";

    const message = document.createElement("p");
    message.textContent = options.message;
    emptyState.appendChild(message);

    if (options.primaryLabel && typeof options.onPrimary === "function") {
        const primaryButton = document.createElement("button");
        primaryButton.type = "button";
        primaryButton.className = "btn btn-primary";
        primaryButton.textContent = options.primaryLabel;
        primaryButton.addEventListener("click", options.onPrimary);
        emptyState.appendChild(primaryButton);
    }

    if (options.secondaryLabel && typeof options.onSecondary === "function") {
        const secondaryButton = document.createElement("button");
        secondaryButton.type = "button";
        secondaryButton.className = "btn btn-secondary";
        secondaryButton.textContent = options.secondaryLabel;
        secondaryButton.addEventListener("click", options.onSecondary);
        emptyState.appendChild(secondaryButton);
    }

    grid.appendChild(emptyState);
}

/**
 * @description Renderiza as abas de contexto (contadores e seleção) e a linha
 * de identificação do contexto (terapeuta/especialidade ou escola/professor).
 * Visível apenas na raiz e fora do módulo Aprender.
 * @returns {Promise<void>}
 */
async function renderContextTabs() {
    const container = document.getElementById("context-tabs");
    const info = document.getElementById("context-info");
    if (!container) return;

    let rootItems = [];
    try {
        rootItems = await db.items.where("parentId").equals(0).toArray();
    } catch (_error) {
        rootItems = [];
    }
    const packs = getStoredCollabPacks();
    const counts = getContextTabCounts(rootItems, packs);
    const visibleTabs = getVisibleContextTabs(workspaceProfile, counts);
    const effectiveTab = resolveEffectiveContextTab(workspaceProfile, activeContextTab, counts);

    // Isolamento estrito: sem contextos externos (ou fora da raiz), sem barra.
    const isVisible = currentParentId === 0 && !isLearningScreen && visibleTabs.length > 0;
    container.hidden = !isVisible;
    if (!isVisible) {
        if (info) info.hidden = true;
        renderWorkspaceProfileUI();
        return;
    }

    container.setAttribute("aria-label", getText("contextTabs.label"));

    const tabLabels = {
        home: getText("contextTabs.home"),
        therapy: getText("contextTabs.therapy"),
        school: getText("contextTabs.school")
    };

    container.innerHTML = "";
    visibleTabs.forEach((tabId) => {
        const button = document.createElement("button");
        button.type = "button";
        button.className = "context-tab";
        button.setAttribute("role", "tab");
        button.setAttribute("aria-selected", String(effectiveTab === tabId));
        button.dataset.contextTab = tabId;

        const label = document.createElement("span");
        label.textContent = tabLabels[tabId];
        const count = document.createElement("span");
        count.className = "context-tab-count";
        count.textContent = String(counts[tabId] || 0);
        button.append(label, count);

        button.addEventListener("click", () => {
            activeContextTab = tabId;
            loadBoard(0);
        });
        container.appendChild(button);
    });

    if (info) {
        const role = effectiveTab === "therapy"
            ? "therapist"
            : effectiveTab === "school" ? "school" : null;
        const rolePacks = role ? packs.filter((pack) => pack.originRole === role) : [];
        if (rolePacks.length > 0) {
            info.textContent = rolePacks
                .map((pack) => {
                    const icon = pack.originRole === "school" ? "🏫" : "🩺";
                    const author = String(pack.authorName || "").trim();
                    const institution = String(pack.institutionOrSpecialty || "").trim();
                    return `${icon} ${institution ? `${author} · ${institution}` : author}`.trim();
                })
                .join("   •   ");
            info.hidden = false;
        } else {
            info.hidden = true;
        }
    }

    renderWorkspaceProfileUI();
}

/**
 * @description Abre o modal de seleção de impressão (recorte do PDF).
 * @returns {void}
 */
function openPrintSelectionModal() {
    lastFocusedElement = document.activeElement;
    closeModals();

    const menu = document.getElementById("side-menu");
    if (menu && menu.classList.contains("open")) {
        toggleMenu();
    }

    populatePrintPackOptions();
    showModal("print-selection-modal", "btn-print-confirm");
}

/**
 * @description Preenche o seletor de pacote específico conforme o recorte
 * (terapia/escola) escolhido no modal de impressão.
 * @returns {void}
 */
function populatePrintPackOptions() {
    const group = document.getElementById("print-pack-group");
    const select = document.getElementById("print-pack-select");
    if (!group || !select) return;

    const scopeElement = document.querySelector('input[name="print-scope"]:checked');
    const scope = scopeElement ? scopeElement.value : "all";
    const role = scope === "therapy" ? "therapist" : scope === "school" ? "school" : null;

    if (!role) {
        group.hidden = true;
        select.innerHTML = "";
        return;
    }

    const previousValue = select.value;
    select.innerHTML = "";

    const allOption = document.createElement("option");
    allOption.value = "";
    allOption.textContent = getText("printBoard.allPacksOption");
    select.appendChild(allOption);

    getStoredCollabPacks()
        .filter((pack) => pack.originRole === role)
        .forEach((pack) => {
            const option = document.createElement("option");
            option.value = String(pack.id);
            const author = String(pack.authorName || "").trim();
            const institution = String(pack.institutionOrSpecialty || "").trim();
            option.textContent = institution ? `${author} · ${institution}` : author;
            select.appendChild(option);
        });

    if (previousValue && [...select.options].some((option) => option.value === previousValue)) {
        select.value = previousValue;
    }
    group.hidden = false;
}

/**
 * @description Confirma o recorte do modal e gera o PDF segmentado correspondente.
 * @returns {Promise<void>}
 */
async function confirmPrintSelection() {
    const scopeElement = document.querySelector('input[name="print-scope"]:checked');
    const scope = scopeElement ? scopeElement.value : "all";
    const select = document.getElementById("print-pack-select");
    const packId = (scope === "therapy" || scope === "school") && select && select.value
        ? select.value
        : null;

    closeModals();
    await generateBoardPdf({ scope, packId });
}

/* ----------------------------------------------------------------------
   11. LIMPEZA DE DADOS LOCAIS
---------------------------------------------------------------------- */

/**
 * @description Restaura o aplicativo ao estado de fábrica após confirmação no modal.
 * Limpa IndexedDB (items/logs), preferências do localStorage, reexecuta o seed
 * oficial e recarrega a prancha na raiz. Não executa sem o clique em "Sim, Restaurar".
 * @returns {Promise<void>}
 * @throws {Error} Não propaga; exibe alert com factoryReset.error.
 */
async function restoreFactoryDefaults() {
    try {
        closeModals();

        const preferenceKeys = [
            "talktoyou_language",
            "talktoyou_grid_pref",
            "talktoyou_debounce",
            "talktoyou_voice",
            "talktoyou_rate",
            "talktoyou_pitch",
            "learning_module_enabled",
            "talktoyou_learning_enabled",
            "selected_learning_folder",
            "installed_seed_version",
            "talktoyou_seed_version",
            "talktoyou_app_version",
            "talktoyou_db_schema_version",
            "talktoyou_system_logs",
            "talktoyou_telemetry_metrics",
            "talktoyou_collab_packs",
            "talktoyou_learning_scope",
            "talktoyou_workspace_profile",
            "talktoyou_context_roots"
        ];

        preferenceKeys.forEach((key) => {
            localStorage.removeItem(key);
        });

        if (window.TalkToYouTelemetry && typeof TalkToYouTelemetry.clearLogs === "function") {
            await TalkToYouTelemetry.clearLogs();
        }

        if (typeof window.restoreFactoryBoard === "function") {
            await window.restoreFactoryBoard();
        } else if (typeof window.resetarPranchaPadrao === "function") {
            await window.resetarPranchaPadrao({ skipConfirm: true });
        }

        window.location.reload();
    } catch (error) {
        console.error("Erro ao restaurar padrões de fábrica:", error);
        alert(getText("factoryReset.error") || getText("messages.clearDataError"));
    }
}

/**
 * @description Compatibilidade com o fluxo legado de limpeza (redireciona ao reset de fábrica).
 * @returns {Promise<void>}
 * @throws {Error} Não propaga; delega a restoreFactoryDefaults.
 */
async function clearApplicationData() {
    return restoreFactoryDefaults();
}

/* ----------------------------------------------------------------------
   12. PIX / DOAÇÃO
---------------------------------------------------------------------- */

/**
 * @description Copia texto para a área de transferência (Clipboard API ou fallback).
 * @param {string} text - Texto a copiar.
 * @returns {Promise<void>}
 * @throws {Error} Lança clipboard_unavailable se execCommand falhar sem Clipboard API.
 */
async function copyTextToClipboard(text) {
    if (navigator.clipboard && window.isSecureContext) {
        await navigator.clipboard.writeText(text);
        return;
    }

    const textarea = document.createElement("textarea");

    textarea.value = text;
    textarea.setAttribute("readonly", "");
    textarea.style.position = "fixed";
    textarea.style.left = "-9999px";
    document.body.appendChild(textarea);
    textarea.select();

    const copied = document.execCommand("copy");

    document.body.removeChild(textarea);

    if (!copied) {
        throw new Error("clipboard_unavailable");
    }
}

/**
 * @description Copia a chave PIX e exibe feedback visual no botão acionado.
 * @param {Event} [event] - Clique (evita propagação no menu de doação).
 * @returns {Promise<void>}
 * @throws {Error} Não propaga; exibe alert com chave PIX em fallback.
 */
async function copyPix(event) {
    if (event && typeof event.stopPropagation === "function") {
        event.stopPropagation();
    }

    const triggerButton = event?.currentTarget instanceof HTMLElement
        ? event.currentTarget
        : null;

    try {
        await copyTextToClipboard(TALKTOYOU_PIX_KEY);
        showPixCopyFeedback(triggerButton);
    } catch (error) {
        console.error("Erro ao copiar chave PIX:", error);
        alert(`${getText("messages.copyPixFallback")} ${TALKTOYOU_PIX_KEY}`);
    }
}

/**
 * @description Altera temporariamente o rótulo do(s) botão(ões) PIX para "Copiado!".
 * @param {HTMLElement|null} [primaryButton=null] - Botão clicado (prioridade no feedback).
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function showPixCopyFeedback(primaryButton = null) {
    const buttons = primaryButton
        ? [primaryButton]
        : [
            document.getElementById("btn-copy-pix-menu"),
            document.getElementById("btn-copy-pix-modal")
        ].filter(Boolean);

    const copiedLabel = getText("messages.copied");

    buttons.forEach((button) => {
        const labelSpan = button.querySelector("span[data-i18n], span");
        const restoreTarget = labelSpan || button;
        const previousText = restoreTarget.textContent;

        restoreTarget.textContent = copiedLabel;
        button.setAttribute("aria-live", "polite");

        setTimeout(() => {
            restoreTarget.textContent = previousText;
            button.removeAttribute("aria-live");
        }, 2000);
    });
}

/* ----------------------------------------------------------------------
   13. PEQUENOS UTILITÁRIOS DE DOM
---------------------------------------------------------------------- */

/**
 * @description Lê o valor de um input/select pelo ID.
 * @param {string} elementId - ID do elemento.
 * @returns {string|undefined} Valor atual ou undefined se ausente.
 * @throws {Error} Não propaga exceções.
 */
function getValue(elementId) {
    return document.getElementById(elementId)?.value;
}

/**
 * @description Define o valor de um input/select pelo ID.
 * @param {string} elementId - ID do elemento.
 * @param {string|number} value - Valor a atribuir.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function setValue(elementId, value) {
    const element = document.getElementById(elementId);

    if (element) {
        element.value = value;
    }
}

/**
 * @description Define innerText de um elemento usando chave i18n (getText).
 * @param {string} elementId - ID do elemento.
 * @param {string} textKey - Chave de tradução (ex.: modal.save).
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function setText(elementId, textKey) {
    setTextContent(elementId, getText(textKey));
}

/**
 * @description Define innerText de um elemento pelo ID.
 * @param {string} elementId - ID do elemento.
 * @param {string} value - Texto literal.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function setTextContent(elementId, value) {
    const element = document.getElementById(elementId);

    if (element) {
        element.innerText = value;
    }
}

/**
 * @description Define style.display de um elemento pelo ID.
 * @param {string} elementId - ID do elemento.
 * @param {string} value - Valor CSS display (ex.: none, block, flex).
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function setDisplay(elementId, value) {
    const element = document.getElementById(elementId);

    if (element) {
        element.style.display = value;
    }
}

/* ----------------------------------------------------------------------
   14. INTERNACIONALIZAÇÃO / IDIOMAS

   Este bloco integra o app.js com o arquivo js/i18n.js.

   Objetivo acadêmico e prático:
   - permitir que o aplicativo detecte o idioma do aparelho;
   - permitir troca manual de idioma pelo cuidador/responsável;
   - traduzir a interface sem apagar dados locais;
   - traduzir apenas os cards oficiais do sistema;
   - preservar integralmente os cards criados pelo usuário.

   Decisão importante:
   Cards personalizados não são traduzidos automaticamente.
   Isso evita alterar nomes próprios, rotinas familiares, expressões afetivas,
   termos terapêuticos, adaptações escolares ou frases criadas para uma pessoa
   específica.

   Para que um card oficial do sistema possa ser traduzido, ele precisa ter
   uma propriedade systemKey compatível com o dicionário do i18n.js.
   Exemplo:
   {
       label: "Água",
       type: "card",
       parentId: 1,
       systemKey: "water"
   }
---------------------------------------------------------------------- */

/**
 * @description Inicializa idioma, List Tiles de preferência e evento talktoyou:language-changed.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function initializeInternationalization() {
    if (!window.TalkToYouI18n) {
        console.warn(
            "[TalkToYou] js/i18n.js não foi encontrado. " +
            "A interface continuará funcionando no idioma padrão."
        );
        return;
    }

    TalkToYouI18n.populateLanguageSelect("language-select");
    TalkToYouI18n.applyTranslations();
    updateLanguagePreferenceSubtitle();
    updateGridPreferenceSubtitle();
    updateLanguageLinks();

    const languageSelect = document.getElementById("language-select");

    if (languageSelect) {
        languageSelect.removeEventListener("change", handleLanguageSelectChange);
        languageSelect.addEventListener("change", handleLanguageSelectChange);
    }

    window.removeEventListener("talktoyou:language-changed", handleLanguageChangedEvent);
    window.addEventListener("talktoyou:language-changed", handleLanguageChangedEvent);
}

/**
 * @description Trata a troca manual de idioma no select legado (#language-select), se existir.
 * @param {Event} event - Evento change do select.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function handleLanguageSelectChange(event) {
    if (!window.TalkToYouI18n) return;

    TalkToYouI18n.changeLanguage(event.target.value);
}

/**
 * @description Reage ao evento talktoyou:language-changed (UI, vozes, prancha ou Aprender).
 * @returns {Promise<void>}
 * @throws {Error} Não propaga exceções.
 */
async function handleLanguageChangedEvent() {
    if (!window.TalkToYouI18n) return;

    TalkToYouI18n.applyTranslations();
    updateLanguagePreferenceSubtitle();
    updateGridPreferenceSubtitle();
    updateLanguageLinks();
    populateVoiceList();

    /*
        Recarrega a prancha atual para que os cards oficiais sejam exibidos
        no idioma selecionado. Os cards personalizados permanecem inalterados.
    */
    if (isLearningScreen) {
        await renderLearningHome();
    } else {
        await loadBoard(currentParentId);
    }
}

/**
 * @description Atualiza href de ajuda e privacidade conforme idioma (TalkToYouI18n).
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function updateLanguageLinks() {
    if (!window.TalkToYouI18n) return;

    const languageConfig = TalkToYouI18n.getLanguageConfig();
    const helpLink = document.getElementById("link-help");
    const privacyLink = document.getElementById("link-privacy");

    if (helpLink && languageConfig.helpPage) {
        helpLink.href = languageConfig.helpPage;
    }

    if (privacyLink && languageConfig.privacyPage) {
        privacyLink.href = languageConfig.privacyPage;
    }
}

/**
 * Retorna o rótulo visual de um card.
 *
 * Se o card for oficial do sistema e tiver systemKey, tenta traduzir.
 * Se for card criado pelo usuário, retorna o label original.
 */

/*
============================================================
MAPA DE RECONHECIMENTO DE CARDS OFICIAIS ANTIGOS

Algumas instalações podem ter cards oficiais criados antes da adoção
de systemKey. Este mapa permite reconhecer esses cards pelo nome original
em português e aplicar tradução/ícone corretamente.

Cards personalizados não são afetados, a menos que tenham exatamente o
mesmo rótulo de um card oficial.
============================================================
*/
const SYSTEM_LABEL_TO_KEY = {
    "eu quero": "want",
    "comunicação": "communication",
    "como estou": "feelings",
    "comer": "want_comer",
    "beber": "drink",
    "rotina": "routine",
    "sensorial": "sensory",
    "emergência": "emergency",
    "pessoas": "people",
    "brincar": "want_brincar",
    "água": "drink_agua",
    "leite": "drink_leite",
    "suco": "drink_suco",
    "banheiro": "routine_banheiro",
    "ajuda": "communication_ajuda",
    "colo": "want_colo",
    "abraço": "want_abraco",
    "dormir": "sleep",
    "passear": "routine_passear",
    "desenho": "play_desenho",
    "música": "play_musica",
    "celular": "want_celular",
    "ficar sozinho": "want_ficar_sozinho",
    "sim": "yes",
    "não": "no",
    "mais": "communication_mais",
    "acabou": "communication_acabou",
    "quero": "communication_quero",
    "não quero": "communication_nao_quero",
    "parar": "stop",
    "espera": "communication_espera",
    "vamos": "communication_vamos",
    "aqui": "communication_aqui",
    "lá": "communication_la",
    "de novo": "communication_de_novo",
    "gostei": "communication_gostei",
    "não gostei": "communication_nao_gostei",
    "obrigado": "communication_obrigado",
    "desculpa": "communication_desculpa",
    "feliz": "happy",
    "triste": "sad",
    "bravo": "feelings_bravo",
    "com medo": "feelings_com_medo",
    "ansioso": "feelings_ansioso",
    "cansado": "feelings_cansado",
    "com dor": "pain",
    "com fome": "hungry",
    "com sede": "thirsty",
    "com sono": "feelings_com_sono",
    "calor": "feelings_calor",
    "frio": "feelings_frio",
    "doente": "feelings_doente",
    "nervoso": "feelings_nervoso",
    "confuso": "feelings_confuso",
    "estou bem": "feelings_estou_bem",
    "não estou bem": "emergency_nao_estou_bem",
    "maçã": "food_maca",
    "banana": "food_banana",
    "pão": "food_pao",
    "arroz": "food_arroz",
    "feijão": "food_feijao",
    "macarrão": "food_macarrao",
    "carne": "food_carne",
    "frango": "food_frango",
    "ovo": "food_ovo",
    "biscoito": "food_biscoito",
    "bolo": "food_bolo",
    "chocolate": "food_chocolate",
    "sorvete": "food_sorvete",
    "pizza": "food_pizza",
    "batata frita": "food_batata_frita",
    "almoço": "routine_almoco",
    "jantar": "routine_jantar",
    "lanche": "food_lanche",
    "vitamina": "drink_vitamina",
    "iogurte": "drink_iogurte",
    "achocolatado": "drink_achocolatado",
    "chá": "drink_cha",
    "refrigerante": "drink_refrigerante",
    "acordar": "routine_acordar",
    "escovar dentes": "routine_escovar_dentes",
    "banho": "bath",
    "trocar roupa": "routine_trocar_roupa",
    "café da manhã": "routine_cafe_da_manha",
    "escola": "school",
    "tarefa": "routine_tarefa",
    "terapia": "routine_terapia",
    "remédio": "medicine",
    "descansar": "routine_descansar",
    "barulho alto": "loudNoise",
    "quero silêncio": "sensory_quero_silencio",
    "luz forte": "tooMuchLight",
    "está muito cheio": "sensory_esta_muito_cheio",
    "estou incomodado": "sensory_estou_incomodado",
    "quero descansar": "sensory_quero_descansar",
    "quero balançar": "sensory_quero_balancar",
    "quero apertar": "sensory_quero_apertar",
    "não toque em mim": "sensory_nao_toque_em_mim",
    "pode me abraçar": "sensory_pode_me_abracar",
    "preciso de pausa": "breakTime",
    "preciso de ajuda": "emergency_preciso_de_ajuda",
    "estou com dor": "emergency_pain",
    "quero ir embora": "emergency_quero_ir_embora",
    "estou perdido": "emergency_estou_perdido",
    "chamar mamãe": "emergency_chamar_mamae",
    "chamar papai": "emergency_chamar_papai",
    "ligar mamãe": "emergency_ligar_mamae",
    "ligar papai": "emergency_ligar_papai",
    "chamar professor": "emergency_chamar_professor",
    "banheiro urgente": "emergency_banheiro_urgente",
    "machucou": "emergency_machucou",
    "pare agora": "emergency_pare_agora",
    "mamãe": "mother",
    "papai": "father",
    "vovó": "people_vovo",
    "vovô": "people_vovo_2",
    "irmão": "people_irmao",
    "irmã": "people_irma",
    "professor": "teacher",
    "terapeuta": "people_terapeuta",
    "médico": "people_medico",
    "amigo": "people_amigo",
    "bola": "play_bola",
    "carrinho": "play_carrinho",
    "boneca": "play_boneca",
    "blocos": "play_blocos",
    "quebra-cabeça": "play_quebra_cabeca",
    "desenhar": "play_desenhar",
    "massinha": "play_massinha",
    "livro": "play_livro",
    "tablet": "play_tablet",
    "parquinho": "play_parquinho",
};

/**
 * @description Infere systemKey de cards antigos sem metadado, pelo rótulo em português.
 * @param {string} label - Texto do card (label salvo).
 * @returns {string|null} systemKey reconhecido ou null.
 * @throws {Error} Não propaga exceções.
 */
function inferSystemKeyFromLabel(label) {
    const normalized = String(label || "").trim().toLowerCase();
    return SYSTEM_LABEL_TO_KEY[normalized] || null;
}


/**
 * @description Retorna idioma atual para rótulos de cards (via TalkToYouI18n ou pt-BR).
 * @returns {string} Código BCP 47 (pt-BR, en-US, es-ES).
 * @throws {Error} Não propaga exceções.
 */
function getCurrentContentLanguage() {
    if (
        window.TalkToYouI18n &&
        typeof TalkToYouI18n.getCurrentLanguage === "function"
    ) {
        return TalkToYouI18n.getCurrentLanguage();
    }

    return "pt-BR";
}

/**
 * @description Retorna rótulo oficial traduzido (sem customLabels) para cards do sistema.
 * @param {object} item - Registro Dexie com systemKey ou label legado.
 * @param {string|null} [language=null] - Idioma; usa getCurrentContentLanguage se omitido.
 * @returns {string} Texto oficial ou item.label.
 * @throws {Error} Não propaga exceções.
 */
function getOfficialDisplayLabel(item, language = null) {
    if (!item) {
        return "";
    }

    const selectedLanguage = language || getCurrentContentLanguage();
    const systemKey = item.systemKey || inferSystemKeyFromLabel(item.label);

    if (
        window.TalkToYouI18n &&
        systemKey &&
        TalkToYouI18n.isSystemCard(systemKey)
    ) {
        const translatedLabel = TalkToYouI18n.translateSystemCard(
            systemKey,
            selectedLanguage
        );

        if (translatedLabel) {
            return translatedLabel;
        }
    }

    return item.label || "";
}

/**
 * @description Retorna personalização textual por idioma (customLabels ou customLabel legado).
 * @param {object} item - Registro Dexie.
 * @param {string|null} [language=null] - Idioma alvo.
 * @returns {string|null} Rótulo personalizado ou null.
 * @throws {Error} Não propaga exceções.
 */
function getLocalizedCustomLabel(item, language = null) {
    if (!item) {
        return null;
    }

    const selectedLanguage = language || getCurrentContentLanguage();

    if (
        item.customLabels &&
        typeof item.customLabels === "object" &&
        item.customLabels[selectedLanguage]
    ) {
        return item.customLabels[selectedLanguage];
    }

    if (!item.customLabels && item.customLabel) {
        return item.customLabel;
    }

    return null;
}

/**
 * @description Rótulo exibido no card: customLabels têm prioridade; senão tradução oficial ou label.
 * @param {object} item - Registro Dexie ou card virtual.
 * @param {string|null} [language=null] - Idioma de exibição.
 * @returns {string} Texto para UI, TTS e PDF.
 * @throws {Error} Não propaga exceções.
 */
function getDisplayLabel(item, language = null) {
    if (!item) {
        return "";
    }

    /*
        Personalização por idioma tem prioridade absoluta.
        Isso permite editar um card oficial em inglês sem alterar o texto em
        português ou espanhol.
    */
    const customLabel = getLocalizedCustomLabel(item, language);

    if (customLabel) {
        return customLabel;
    }

    return getOfficialDisplayLabel(item, language);
}


/**
 * @description URL da imagem do card (foto do usuário ou placeholder SVG com emoji).
 * @param {object} item - Registro Dexie.
 * @param {string|null} [translatedLabel=null] - Rótulo para placeholder; usa getDisplayLabel se omitido.
 * @returns {string|null} Data URL ou URL da imagem.
 * @throws {Error} Não propaga exceções.
 */
function getCardVisualImage(item, translatedLabel = null) {
    /*
        Retorna a imagem visual que deve aparecer no card.

        Para fotos reais escolhidas pelo usuário:
        - mantém a imagem original.

        Para placeholders SVG do sistema:
        - regenera a imagem usando apenas emoji;
        - não coloca texto dentro da imagem;
        - permite que o rótulo abaixo do card seja traduzido separadamente.
    */
    if (!item) {
        return null;
    }

    const image = item.image || "";

    if (
        image &&
        !String(image).startsWith("data:image/svg+xml")
    ) {
        return image;
    }

    const displayLabel = translatedLabel || getDisplayLabel(item);
    const systemKey = item.systemKey || inferSystemKeyFromLabel(item.label);
    const emoji = getSystemCardEmoji(systemKey || item);

    if (typeof getPlaceholderImage === "function") {
        return getPlaceholderImage(displayLabel, systemKey, emoji);
    }

    return image || null;
}

/**
 * @description Identifica placeholders SVG gerados pelo sistema (não fotos JPEG/PNG).
 * @param {string} image - Valor do campo image.
 * @returns {boolean} true se for data:image/svg+xml.
 * @throws {Error} Não propaga exceções.
 */
function isGeneratedPlaceholderImage(image) {
    if (!image || typeof image !== "string") {
        return false;
    }

    return image.startsWith("data:image/svg+xml");
}

/**
 * @description Retorna emoji oficial de card do sistema (banco ou getSystemCardEmojiFromSeed).
 * @param {object|string} itemOrKey - Item Dexie ou systemKey.
 * @returns {string} Emoji ou 💬 como fallback.
 * @throws {Error} Não propaga exceções.
 */
function getSystemCardEmoji(itemOrKey) {
    /*
        Retorna o emoji associado a um card oficial.

        Correção importante:
        Esta função NÃO chama window.getSystemCardEmoji(), porque ela mesma
        pode estar exposta nesse nome. Fazer isso gera recursão infinita.

        A fonte real dos ícones vem de dexie-setup.js, exposta como:
        window.getSystemCardEmojiFromSeed(systemKey)
    */
    if (!itemOrKey) {
        return "💬";
    }

    let systemKey = null;

    if (typeof itemOrKey === "string") {
        systemKey = itemOrKey;
    } else {
        systemKey = itemOrKey.systemKey || inferSystemKeyFromLabel(itemOrKey.label);

        if (itemOrKey.emoji) {
            return itemOrKey.emoji;
        }
    }

    if (
        systemKey &&
        typeof window.getSystemCardEmojiFromSeed === "function"
    ) {
        return window.getSystemCardEmojiFromSeed(systemKey) || "💬";
    }

    return "💬";
}

/**
 * @description Retorna código BCP 47 para síntese de voz (voiceLang do i18n).
 * @returns {string} Ex.: pt-BR, en-US, es-ES.
 * @throws {Error} Não propaga exceções.
 */
function getSpeechLanguage() {
    if (window.TalkToYouI18n) {
        const config = TalkToYouI18n.getLanguageConfig();

        if (config && config.voiceLang) {
            return config.voiceLang;
        }
    }

    return "pt-BR";
}

/**
 * @description Resolve textos da interface do PWA usando chaves aninhadas do i18n.js (ex.: board.home).
 * @param {string} key - Caminho da tradução com pontos (ex.: messages.saveError).
 * @returns {string} Texto traduzido no idioma atual ou a própria chave se não encontrada.
 * @throws {Error} Não propaga exceções.
 */
function getText(key) {
    if (window.TalkToYouI18n) {
        const translated = TalkToYouI18n.t(key);

        if (translated && translated !== key) {
            return translated;
        }
    }

    return key;
}

/* ----------------------------------------------------------------------
   15. VERSIONAMENTO DA APLICAÇÃO

   Esta seção registra localmente a versão do aplicativo e da estrutura
   do banco utilizada no aparelho.

   A intenção não é controlar usuário, login ou nuvem.
   Tudo fica local.

   Valor acadêmico:
   Essa estratégia permite documentar a evolução do app e diferenciar
   mudanças técnicas de mudanças terapêuticas ou educacionais.
---------------------------------------------------------------------- */

/**
 * @description Registra versão do app e schema do banco no localStorage (rastreabilidade).
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function registerApplicationVersion() {
    const previousAppVersion = localStorage.getItem(APP_VERSION_STORAGE_KEY);
    const previousDbSchemaVersion = localStorage.getItem(DB_SCHEMA_STORAGE_KEY);

    /*
        Primeiro uso ou atualização detectada.
    */
    if (previousAppVersion !== APP_RUNTIME_VERSION) {
        console.log(
            `[TalkToYou] Versão do app: ${previousAppVersion || "primeira instalação"} -> ${APP_RUNTIME_VERSION}`
        );

        localStorage.setItem(APP_VERSION_STORAGE_KEY, APP_RUNTIME_VERSION);
    }

    /*
        Registra a versão da estrutura do banco local.

        Neste momento, o controle estrutural principal ainda está no Dexie,
        dentro de dexie-setup.js. Este registro ajuda na rastreabilidade.
    */
    if (previousDbSchemaVersion !== String(APP_DB_SCHEMA_VERSION)) {
        console.log(
            `[TalkToYou] Versão do banco local: ${previousDbSchemaVersion || "primeira instalação"} -> ${APP_DB_SCHEMA_VERSION}`
        );

        localStorage.setItem(DB_SCHEMA_STORAGE_KEY, String(APP_DB_SCHEMA_VERSION));
    }
}

/**
 * @description Expõe versões do app/seed/banco no console (TalkToYouDebugVersion).
 * @returns {object} Objeto com versões em execução e armazenadas.
 * @throws {Error} Não propaga exceções.
 */
function TalkToYouDebugVersion() {
    const info = {
        appVersion: APP_RUNTIME_VERSION,
        seedVersion: APP_SEED_VERSION,
        dbSchemaVersion: APP_DB_SCHEMA_VERSION,
        storedAppVersion: localStorage.getItem(APP_VERSION_STORAGE_KEY),
        storedSeedVersion: localStorage.getItem("talktoyou_seed_version"),
        storedDbSchemaVersion: localStorage.getItem(DB_SCHEMA_STORAGE_KEY)
    };

    console.table(info);

    return info;
}

/* ============================================================
   MÓDULO APRENDER — renderização (máquina de estados no learning-service.js)
============================================================ */

/**
 * @description Carrega pasta pai completa do Dexie.
 * @param {number} folderId - ID da pasta.
 * @returns {Promise<object|null|undefined>} Registro da pasta ou null se ID inválido.
 * @throws {Error} Pode propagar falhas de Dexie.
 */
async function fetchFolderForLearning(folderId) {
    const numericId = parseInt(folderId, 10);

    if (Number.isNaN(numericId)) {
        return null;
    }

    return db.items.get(numericId);
}

/**
 * @description Cards filhos diretos (type card) de uma pasta.
 * @param {number} folderId - ID da pasta pai.
 * @returns {Promise<object[]>} Cards com parentId igual ao folderId.
 * @throws {Error} Pode propagar falhas de Dexie.
 */
async function fetchChildCardsForLearning(folderId) {
    const items = await db.items.where("parentId").equals(folderId).toArray();

    const eligible = items.filter((item) =>
        item && item.type === "card" && item.isEmergency !== true
    );

    // Filtro opcional de escopo COLLAB_PACK (null = prancha toda, padrão v1.2.1).
    return filterItemsByCollabScope(eligible, await getLearningScopeItemIds());
}

/**
 * @description Distratores de outras pastas para o tabuleiro de escolhas.
 * @param {number} folderId - Pasta da atividade (excluída do pool).
 * @param {Array<number|string>} excludeIds - IDs já usados (pai, filho correto).
 * @param {number} [limit=3] - Quantidade máxima de distratores.
 * @returns {Promise<object[]>} Cards aleatórios de outras categorias.
 * @throws {Error} Pode propagar falhas de Dexie.
 */
async function fetchDistractorCardsForLearning(folderId, excludeIds, limit = 3) {
    const excludeSet = new Set(excludeIds.map((id) => String(id)));
    const allCards = await db.items.where("type").equals("card").toArray();

    // Filtro opcional de escopo COLLAB_PACK (null = prancha toda, padrão v1.2.1).
    const scopeIds = await getLearningScopeItemIds();
    const pool = filterItemsByCollabScope(allCards, scopeIds).filter((card) =>
        card.isEmergency !== true &&
        String(card.parentId) !== String(folderId) &&
        !excludeSet.has(String(card.id))
    );

    for (let i = pool.length - 1; i > 0; i--) {
        const j = Math.floor(Math.random() * (i + 1));
        const temp = pool[i];
        pool[i] = pool[j];
        pool[j] = temp;
    }

    return pool.slice(0, limit);
}

/**
 * @description Reproduz áudio CAA (audioBlob prioritário, senão TTS) — igual ao tabuleiro principal.
 * @param {Array<object>} items - Um ou mais itens Dexie.
 * @returns {Promise<void>}
 * @throws {Error} Pode propagar falhas de playSequenceFluida ou speakText.
 */
async function playLearningSequence(items) {
    if (typeof playSequenceFluida === "function") {
        await playSequenceFluida(items);
        return;
    }

    if (typeof speakText === "function" && items && items.length > 0) {
        const phrase = items.map((item) => getDisplayLabel(item)).join(" ").trim();
        await new Promise((resolve) => speakText(phrase, resolve));
    }
}

/** @description Chave localStorage do escopo opcional do Aprender (pacote). @type {string} */
const LEARNING_SCOPE_STORAGE_KEY = "talktoyou_learning_scope";

/**
 * @description Pacote selecionado como escopo do Aprender (null = prancha toda).
 * @returns {object|null}
 */
function getSelectedLearningScopePack() {
    const select = document.getElementById("learning-scope-select");
    const rawValue = select ? select.value : localStorage.getItem(LEARNING_SCOPE_STORAGE_KEY);
    if (!rawValue) {
        return null;
    }
    return getStoredCollabPacks().find((pack) => pack.id === rawValue) || null;
}

/**
 * @description IDs permitidos pelo escopo do Aprender (null = sem restrição).
 * @returns {Promise<Set<number>|null>}
 */
async function getLearningScopeItemIds() {
    const pack = getSelectedLearningScopePack();
    if (!pack) {
        return null;
    }
    const allItems = await db.items.toArray();
    return collectCollabPackItemIds(pack, allItems);
}

/**
 * @description Lê ID da pasta em #selected_learning_folder / localStorage.
 * @returns {number|null} ID numérico ou null se inválido.
 * @throws {Error} Não propaga exceções.
 */
function getSelectedLearningFolderId() {
    const select = document.getElementById("selected_learning_folder");
    const savedValue = select
        ? select.value
        : localStorage.getItem(SELECTED_LEARNING_FOLDER_KEY);

    if (!savedValue) {
        return null;
    }

    const numericId = parseInt(savedValue, 10);

    return Number.isNaN(numericId) ? null : numericId;
}

/**
 * @description Oculta barra do seletor de categorias.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function hideLearningFolderBar() {
    const bar = document.getElementById("learning-folder-bar");

    if (bar) {
        bar.style.display = "none";
    }
}

/**
 * @description Exibe faixa visível de feedback do Aprender (acerto/erro + progresso).
 * @param {{ message?: string, progress?: number, showNewChallenge?: boolean, kind?: string }} options
 * @returns {void}
 */
function showLearningFeedback(options = {}) {
    const banner = document.getElementById("learning-feedback");
    const text = document.getElementById("learning-feedback-text");
    const progress = document.getElementById("learning-progress-text");
    const button = document.getElementById("btn-learning-new-challenge");

    if (!banner || !text) return;

    text.textContent = options.message || "";
    if (progress) {
        progress.textContent = typeof options.progress === "number"
            ? getText("learning.progress").replace("{count}", String(options.progress))
            : "";
    }
    if (button) {
        button.hidden = !options.showNewChallenge;
    }
    banner.dataset.kind = options.kind || "info";
    banner.hidden = false;
}

/**
 * @description Oculta a faixa de feedback do Aprender.
 * @returns {void}
 */
function hideLearningFeedback() {
    const banner = document.getElementById("learning-feedback");
    if (banner) {
        banner.hidden = true;
    }
}

/**
 * @description Renderiza seletor #selected_learning_folder (fase CONFIG).
 * @returns {Promise<void>}
 * @throws {Error} Pode propagar falhas de Dexie ao listar pastas.
 */
async function renderLearningFolderSelector() {
    const boardContainer = document.querySelector(".board-container");
    const grid = document.getElementById("board-grid");

    if (!boardContainer || !grid) {
        return;
    }

    let bar = document.getElementById("learning-folder-bar");

    if (!bar) {
        bar = document.createElement("div");
        bar.id = "learning-folder-bar";
        bar.className = "learning-folder-bar";
        boardContainer.insertBefore(bar, grid);
    }

    bar.innerHTML = "";
    bar.style.display = "flex";

    const label = document.createElement("label");
    label.setAttribute("for", "selected_learning_folder");
    label.textContent = getText("learning.folderSelectLabel");

    const select = document.createElement("select");
    select.id = "selected_learning_folder";
    select.className = "learning-folder-select";

    const placeholder = document.createElement("option");
    placeholder.value = "";
    placeholder.textContent = getText("learning.folderSelectLabel");
    placeholder.disabled = true;
    select.appendChild(placeholder);

    const folders = await db.items.where("type").equals("folder").toArray();

    // Escopo opcional: com pacote selecionado, só pastas daquele pacote são listadas.
    const scopeIds = await getLearningScopeItemIds();
    const visibleFolders = scopeIds
        ? folders.filter((folder) => scopeIds.has(Number(folder.id)))
        : folders;

    visibleFolders.forEach((folder) => {
        const option = document.createElement("option");
        option.value = String(folder.id);
        option.textContent = getDisplayLabel(folder);
        select.appendChild(option);
    });

    const savedValue = localStorage.getItem(SELECTED_LEARNING_FOLDER_KEY);

    if (savedValue) {
        select.value = savedValue;
    }

    select.addEventListener("change", () => {
        localStorage.setItem(SELECTED_LEARNING_FOLDER_KEY, select.value);
    });

    bar.appendChild(label);
    bar.appendChild(select);

    // Seletor de escopo (aditivo): só aparece quando há pacotes recebidos;
    // sem pacotes ou em "Toda a prancha", o Aprender se comporta como na v1.2.1.
    const collabPacks = getStoredCollabPacks();
    if (collabPacks.length > 0) {
        const scopeLabel = document.createElement("label");
        scopeLabel.setAttribute("for", "learning-scope-select");
        scopeLabel.textContent = getText("learning.scopeLabel");

        const scopeSelect = document.createElement("select");
        scopeSelect.id = "learning-scope-select";
        scopeSelect.className = "learning-folder-select";

        const allOption = document.createElement("option");
        allOption.value = "";
        allOption.textContent = getText("learning.scopeAll");
        scopeSelect.appendChild(allOption);

        collabPacks.forEach((pack) => {
            const option = document.createElement("option");
            option.value = pack.id;
            option.textContent = `${getText("learning.scopePackPrefix")} ${pack.authorName || ""} (${pack.institutionOrSpecialty || ""})`;
            scopeSelect.appendChild(option);
        });

        scopeSelect.value = localStorage.getItem(LEARNING_SCOPE_STORAGE_KEY) || "";
        scopeSelect.addEventListener("change", async () => {
            localStorage.setItem(LEARNING_SCOPE_STORAGE_KEY, scopeSelect.value);
            await renderLearningFolderSelector();
        });

        bar.appendChild(scopeLabel);
        bar.appendChild(scopeSelect);
    }
}

/**
 * @description Sincroniza cabeçalho e grade com o estado retornado pelo learning-service.
 * @param {object} state - Snapshot de TalkToYouLearning.getState().
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function renderLearningFromState(state) {
    const pathTextElement = document.getElementById("path-text");
    const grid = document.getElementById("board-grid");

    if (!grid || !state) {
        return;
    }

    if (pathTextElement) {
        pathTextElement.textContent = state.instruction || getText("learning.pathTitle");
    }

    grid.innerHTML = "";

    const isPlaying = state.phase === TalkToYouLearning.PHASE.PLAYING;

    const boardLocked = Boolean(state.boardInputLocked);
    grid.classList.toggle("learning-board-locked", boardLocked);

    state.boardCards.forEach((item) => {
        try {
            const interaction = isPlaying && !boardLocked
                ? { onClick: () => handleLearningBoardClick(item) }
                : {};

            grid.appendChild(createCardElement(item, interaction));
        } catch (itemError) {
            if (window.TalkToYouTelemetry) {
                TalkToYouTelemetry.log("error", "board", "BOARD_ITEM_SKIPPED", {
                    itemId: item && item.id != null ? item.id : undefined,
                    error: itemError && itemError.message ? String(itemError.message) : "render_failed"
                });
            }
        }
    });
}

/**
 * @description Bloqueia ou libera interação visual no tabuleiro do Aprender.
 * @param {boolean} locked - true desativa pointer-events na grade.
 * @returns {void}
 * @throws {Error} Não propaga exceções.
 */
function setLearningBoardPointerLock(locked) {
    const grid = document.getElementById("board-grid");

    if (grid) {
        grid.classList.toggle("learning-board-locked", locked);
    }
}

/**
 * @description Fase CONFIG: seletor de pasta + botões Iniciar Jogo e Voltar.
 * @returns {Promise<void>}
 * @throws {Error} Pode propagar falhas de Dexie ou TalkToYouLearning.
 */
async function renderLearningConfigScreen() {
    isLearningScreen = true;
    hideLearningFeedback();
    setLearningBoardPointerLock(false);
    renderContextTabs();

    if (window.TalkToYouLearning) {
        TalkToYouLearning.enterConfigPhase();
    }

    const backBtn = document.getElementById("header-back");

    if (backBtn) {
        backBtn.style.opacity = "1";
        backBtn.style.pointerEvents = "auto";
    }

    const pathTextElement = document.getElementById("path-text");

    if (pathTextElement) {
        pathTextElement.textContent = getText("learning.pathTitle");
    }

    await renderLearningFolderSelector();

    const grid = document.getElementById("board-grid");

    if (grid) {
        grid.innerHTML = "";
        const actions = TalkToYouLearning.getConfigActions();

        actions.forEach((action) => {
            grid.appendChild(createCardElement(action, {}));
        });
    }
}

/**
 * @description Entrada do módulo Aprender (card virtual na raiz).
 * @returns {Promise<void>}
 * @throws {Error} Não propaga exceções.
 */
async function renderLearningHome() {
    await renderLearningConfigScreen();
}

/**
 * @description Aguarda o navegador pintar a grade antes de disparar áudio do desafio.
 * @returns {Promise<void>}
 * @throws {Error} Não propaga exceções.
 */
function waitForScreenPaint() {
    return new Promise((resolve) => {
        requestAnimationFrame(() => {
            requestAnimationFrame(() => resolve());
        });
    });
}

/**
 * @description Clique em 'Iniciar Jogo': renderiza o tabuleiro primeiro, áudio do desafio depois.
 * @returns {Promise<void>}
 * @throws {Error} Não propaga exceções.
 */
async function handleLearningStartGame() {
    if (!window.TalkToYouLearning) {
        return;
    }

    const folderId = getSelectedLearningFolderId();

    if (folderId === null) {
        alert(getText("learning.selectFolder"));
        return;
    }

    localStorage.setItem(SELECTED_LEARNING_FOLDER_KEY, String(folderId));

    const result = await TalkToYouLearning.startGame(folderId);

    if (!result.ok) {
        if (result.alertMessage) {
            alert(result.alertMessage);
        }

        return;
    }

    isLearningScreen = true;
    hideLearningFeedback();

    await renderLearningFolderSelector();
    renderLearningFromState(TalkToYouLearning.getState());
    showLearningFeedback({
        message: TalkToYouLearning.getState().instruction,
        progress: 0,
        kind: "info"
    });

    await waitForScreenPaint();
    await TalkToYouLearning.playPreparedChallengeAudio();
}

/**
 * @description Clique em card do tabuleiro de jogo (validação userSequence no serviço).
 * @param {object} card - Item Dexie clicado.
 * @returns {Promise<void>}
 * @throws {Error} Não propaga exceções.
 */
async function handleLearningBoardClick(card) {
    if (!window.TalkToYouLearning) {
        return;
    }

    if (
        learningBoardClickBusy ||
        !TalkToYouLearning.isBoardInteractionAllowed()
    ) {
        return;
    }

    learningBoardClickBusy = true;
    setLearningBoardPointerLock(true);

    let keepBoardLocked = false;

    try {
        const result = await TalkToYouLearning.handleBoardClick(card);

        if (result.status === "ignored") {
            return;
        }

        if (result.boardLocked) {
            keepBoardLocked = true;
        }

        if (result.status === "error") {
            renderLearningFromState(TalkToYouLearning.getState());
            showLearningFeedback({
                message: result.message,
                progress: 0,
                kind: "error"
            });
            return;
        }

        if (result.status === "success") {
            renderLearningFromState(TalkToYouLearning.getState());
            showLearningFeedback({
                message: result.message,
                progress: TalkToYouLearning.getState().correctSequenceIds.length,
                showNewChallenge: true,
                kind: "success"
            });
            return;
        }

        if (result.status === "continue") {
            renderLearningFromState(TalkToYouLearning.getState());
            showLearningFeedback({
                message: result.message,
                progress: TalkToYouLearning.getState().userSequence.length,
                kind: "info"
            });
        }
    } finally {
        learningBoardClickBusy = false;

        if (!keepBoardLocked) {
            setLearningBoardPointerLock(false);
        }
    }
}



/*
    Exposição opcional para depuração durante testes.

    Não interfere no funcionamento do app.
*/
window.TalkToYouDebugVersion = TalkToYouDebugVersion;


/*
    Exposição controlada para módulos auxiliares.
    Usada por audio-service.js, pdf-service.js e learning-service.js.
*/
window.getDisplayLabel = getDisplayLabel;
window.getCardVisualImage = getCardVisualImage;
window.getSpeechLanguage = getSpeechLanguage;
window.inferSystemKeyFromLabel = inferSystemKeyFromLabel;
window.getOfficialDisplayLabel = getOfficialDisplayLabel;
window.getLocalizedCustomLabel = getLocalizedCustomLabel;
window.getCurrentContentLanguage = getCurrentContentLanguage;
