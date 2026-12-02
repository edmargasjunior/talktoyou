/**
 * @file feature-help-metadata.js
 * @project TalkToYou - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description metadados estruturados para futura ajuda pesquisável (Etapa 12)
 * @motivation Preparar FeatureHelpMetadata alinhado a ajuda.html sem alterar a UX atual do manual.
 */

/**
 * @typedef {object} FeatureHelpMetadata
 * @property {string} id - Identificador único estável.
 * @property {string} titleKey - Chave i18n ou título de seção do manual.
 * @property {string} description - Resumo técnico (sem PII).
 * @property {string} category - Categoria (board|settings|learning|backup|diagnostics|privacy|support).
 * @property {string[]} keywords - Palavras-chave para busca futura.
 * @property {'basico'|'intermediario'|'avancado'} difficulty - Nível sugerido.
 * @property {string} relatedFile - Arquivo principal.
 * @property {string} [relatedSymbol] - Classe/API/método relacionado.
 * @property {string} [helpAnchor] - Âncora em ajuda.html (ex.: #learning).
 */

/**
 * @description Catálogo estático de funcionalidades documentáveis (PWA).
 * Não substitui ajuda.html; apenas indexa para geração futura de menu/FAQ.
 * @type {FeatureHelpMetadata[]}
 */
const TALKTOYOU_FEATURE_HELP_CATALOG = [
    {
        id: "board.navigate",
        titleKey: "board.home",
        description: "Navegação hierárquica da prancha por parentId.",
        category: "board",
        keywords: ["prancha", "pasta", "card", "navegacao"],
        difficulty: "basico",
        relatedFile: "js/app.js",
        relatedSymbol: "loadBoard",
        helpAnchor: "#inicio"
    },
    {
        id: "board.compose",
        titleKey: "modal.composeMode",
        description: "Composição de frase pasta + card (composeMode).",
        category: "board",
        keywords: ["frase", "compose", "tts"],
        difficulty: "intermediario",
        relatedFile: "js/audio-service.js",
        relatedSymbol: "playSequenceFluida",
        helpAnchor: "#audio"
    },
    {
        id: "settings.language",
        titleKey: "menu.language",
        description: "Idioma da UI via List Tile + modal (pt/en/es).",
        category: "settings",
        keywords: ["idioma", "i18n"],
        difficulty: "basico",
        relatedFile: "js/i18n.js",
        relatedSymbol: "TalkToYouI18n.changeLanguage",
        helpAnchor: "#idioma"
    },
    {
        id: "settings.grid",
        titleKey: "menu.cardSize",
        description: "Tamanho dos cards / colunas da grade.",
        category: "settings",
        keywords: ["grid", "colunas", "acessibilidade"],
        difficulty: "basico",
        relatedFile: "js/app.js",
        relatedSymbol: "updateGridLayout",
        helpAnchor: "#size"
    },
    {
        id: "settings.debounce",
        titleKey: "menu.debounce",
        description: "Proteção contra toques repetidos (desligada por padrão).",
        category: "settings",
        keywords: ["debounce", "motor", "toque"],
        difficulty: "intermediario",
        relatedFile: "js/app.js",
        relatedSymbol: "toggleDebounce",
        helpAnchor: "#debounce"
    },
    {
        id: "learning.toggle",
        titleKey: "learning.menuEnable",
        description: "Toggle learning_module_enabled; card virtual na raiz.",
        category: "learning",
        keywords: ["aprender", "jogo", "distrator"],
        difficulty: "intermediario",
        relatedFile: "js/learning-service.js",
        relatedSymbol: "TalkToYouLearning.setEnabled",
        helpAnchor: "#learning"
    },
    {
        id: "backup.export",
        titleKey: "menu.exportBackup",
        description: "Backup JSON local da prancha (padrão v3).",
        category: "backup",
        keywords: ["backup", "exportar", "importar"],
        difficulty: "intermediario",
        relatedFile: "js/app.js",
        relatedSymbol: "exportarPrancha",
        helpAnchor: "#backup"
    },
    {
        id: "diagnostics.report",
        titleKey: "menu.diagnostics",
        description: "Relatório técnico local sem dados pessoais.",
        category: "diagnostics",
        keywords: ["diagnostico", "log", "telemetria"],
        difficulty: "avancado",
        relatedFile: "js/telemetry-service.js",
        relatedSymbol: "TalkToYouTelemetry",
        helpAnchor: "#diagnostico"
    },
    {
        id: "settings.factoryReset",
        titleKey: "menu.factoryReset",
        description: "Reset de fábrica: limpa IndexedDB/localStorage e recarrega o seed oficial.",
        category: "settings",
        keywords: ["reset", "fabrica", "restaurar", "limpar"],
        difficulty: "avancado",
        relatedFile: "js/app.js",
        relatedSymbol: "restoreFactoryDefaults",
        helpAnchor: "#backup"
    },
    {
        id: "privacy.local",
        titleKey: "menu.privacy",
        description: "Política local-first / LGPD do aparelho.",
        category: "privacy",
        keywords: ["privacidade", "lgpd", "local"],
        difficulty: "basico",
        relatedFile: "privacidade.html",
        helpAnchor: "#privacidade"
    },
    {
        id: "support.pix",
        titleKey: "donation.openFromMenu",
        description: "Apoio ao projeto via chave PIX institucional.",
        category: "support",
        keywords: ["pix", "doacao", "apoio"],
        difficulty: "basico",
        relatedFile: "js/app.js",
        relatedSymbol: "TALKTOYOU_PIX_KEY",
        helpAnchor: "#apoio"
    }
];

/**
 * @description API pública de metadados de ajuda (preparação Etapa 12).
 * @typedef {object} TalkToYouFeatureHelp
 * @property {FeatureHelpMetadata[]} catalog
 * @property {function(string): FeatureHelpMetadata|undefined} getById
 * @property {function(string): FeatureHelpMetadata[]} byCategory
 * @property {function(string): FeatureHelpMetadata[]} search
 */
window.TalkToYouFeatureHelp = {
    catalog: TALKTOYOU_FEATURE_HELP_CATALOG,

    /**
     * @param {string} id
     * @returns {FeatureHelpMetadata|undefined}
     */
    getById(id) {
        return TALKTOYOU_FEATURE_HELP_CATALOG.find((item) => item.id === id);
    },

    /**
     * @param {string} category
     * @returns {FeatureHelpMetadata[]}
     */
    byCategory(category) {
        return TALKTOYOU_FEATURE_HELP_CATALOG.filter((item) => item.category === category);
    },

    /**
     * @description Busca simples por palavras-chave / id / descrição (case-insensitive).
     * @param {string} query
     * @returns {FeatureHelpMetadata[]}
     */
    search(query) {
        const q = String(query || "").trim().toLowerCase();
        if (!q) {
            return [...TALKTOYOU_FEATURE_HELP_CATALOG];
        }
        return TALKTOYOU_FEATURE_HELP_CATALOG.filter((item) => {
            const hay = [item.id, item.description, item.category, ...(item.keywords || [])]
                .join(" ")
                .toLowerCase();
            return hay.includes(q);
        });
    }
};
