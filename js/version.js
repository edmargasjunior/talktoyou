/**
 * @file version.js
 * @project TalkToYou - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description controle centralizado de versões técnicas e de conteúdo do PWA
 * @motivation Separar runtime, seed e schema IndexedDB para evoluir o app sem apagar
 *             personalização terapêutica (vocabulário, imagens, áudios e rotinas locais).
 */

/*
============================================================
TalkToYou - Controle de Versões
Arquivo: js/version.js

Objetivo:
Centralizar as versões técnicas e de conteúdo do aplicativo.

Esta separação é importante porque o app possui camadas diferentes:
- arquivos do sistema;
- cache offline;
- cards oficiais de pré-carga;
- estrutura do banco local.

Isso permite atualizar o app sem apagar indevidamente os dados
personalizados do usuário.
============================================================
*/

/** @description Versão semver do runtime do PWA TalkToYou (APP_RUNTIME_VERSION). @type {string} */
const APP_VERSION = "1.3.0";
/** @description Versão legada do cache (referência); o SW usa APP_VERSION no nome do cache. @type {string} */
const CACHE_VERSION = "1";
/** @description Versão dos cards oficiais de pré-carga (seed). @type {string} */
const SEED_VERSION = "1.0.1";
/** @description Versão do schema IndexedDB (Dexie). @type {number} */
const DB_SCHEMA_VERSION = 4;

/**
 * @description Payload global de versões exposto ao app, Service Worker e depuração.
 * @type {{ APP_VERSION: string, CACHE_VERSION: string, SEED_VERSION: string, DB_SCHEMA_VERSION: number }}
 */
const TalkToYouVersionPayload = {
    APP_VERSION,
    CACHE_VERSION,
    SEED_VERSION,
    DB_SCHEMA_VERSION
};

if (typeof window !== "undefined") {
    window.TalkToYouVersion = TalkToYouVersionPayload;
}

if (typeof self !== "undefined") {
    self.TalkToYouVersion = TalkToYouVersionPayload;
}
