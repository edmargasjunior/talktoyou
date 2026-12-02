/**
 * @file documentacao_etapa1_arquitetura.md
 * @project TalkToYou - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description relatório da Etapa 1 (revisão arquitetural) PWA + Mobile
 * @motivation Registrar o estado arquitetural antes das melhorias de documentação,
 *             sem alterar regras de negócio do produto local-first.
 */

# Etapa 1 — Relatório Arquitetural (PWA + Mobile)

Escopo: **Ambos**. Data: 2026-08-07.  
Prompt: [`documentacao_sistema_prompt.md`](documentacao_sistema_prompt.md).

---

## Parte A — PWA Web

### Módulos e responsabilidades

| Módulo | Papel |
| :--- | :--- |
| `js/version.js` | Versões app/seed/schema → `TalkToYouVersion` |
| `js/telemetry-service.js` | Logs locais sem PII → `TalkToYouTelemetry` |
| `js/dexie-setup.js` | IndexedDB/Dexie, seed oficial |
| `js/audio-service.js` | TTS, sequência, gravação, alarmes |
| `js/pdf-service.js` | Exportação PDF |
| `js/i18n.js` | UI + cards oficiais → `TalkToYouI18n` |
| `js/learning-service.js` | FSM Aprender → `TalkToYouLearning` |
| `js/app.js` | Controlador UI (god object ~2.8k linhas) |
| `sw.js` | Cache offline versionado |

Ordem de carga (`index.html`): version → telemetry → dexie → audio → pdf → i18n → learning → app.

### Achados (sem refatoração estrutural nesta execução)

1. **SRP:** `app.js` concentra UI, CRUD, backup, diagnósticos, Aprender UI, PIX.
2. **SRP:** `dexie-setup.js` mistura schema, seed e placeholders.
3. **i18n.js** mistura API e dicionários volumosos.
4. **audio-service.js** mistura TTS, MediaRecorder e fila de alarmes (globals).
5. APIs públicas `TalkToYou*` bem cabeçalhadas; helpers soltos em `window` (ex. `exportToPDF`).

### Decisão desta execução

Não fragmentar `app.js`/`dexie-setup.js` agora (alto risco de regressão CAA). Documentar mapa, fluxos e metadados de ajuda; Clean Code pontual e comentários POR QUÊ.

---

## Parte B — Mobile Flutter

### Estrutura

Feature-first + Clean Architecture (`lib/app|core|design_system|features|shared`).  
Estado: Riverpod. Rotas: GoRouter. Persistência: SQLite + SharedPreferences.

| Feature | domain | data | presentation |
| :--- | :---: | :---: | :---: |
| board, i18n | sim | sim | sim |
| learning, settings | sim | — | sim |
| backup, support | — | sim | sim |
| diagnostics, splash | — | — | sim |

Camadas incompletas: evolução intencional (não “completar” por estética).

### Achados

1. Docs de interfaces melhores que overrides concretos.
2. `AppLogger` pouco usado fora de repositório/reset; diagnostics usa store próprio.
3. `AppFailure` é o contrato de erro para UI.
4. Zero TODO/FIXME em `lib/` e `android/` nesta varredura.
5. Drift documental: `TalkToYouVersions.appVersion` vs `pubspec` (não alinhado nesta etapa — comportamento de backup).

### Decisão desta execução

Documentar contratos, códigos de falha, FeatureHelpMetadata, fluxos; corrigir motivações obsoletas em comentários; não redesenhar features.

---

## Violações SOLID / Clean Architecture (inventário)

| Item | Tipo | Ação nesta execução |
| :--- | :--- | :--- |
| `app.js` god object | SRP | Documentar + fluxos; sem split |
| Camadas feature incompletas | CA “incompleta” | Preservar / documentar |
| Globals `audio-service` | Acoplamento | Documentar API; sem rename breaking |

---

## Próximas etapas deste ciclo

Etapas 2–18: documentação, metadados de ajuda, diagramas, logging/erros padronizados em docs, onboarding, relatório final — **sem mudança de comportamento**.
