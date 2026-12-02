# Relatório Técnico Estruturante — TalkToYou (PWA × Mobile)

**Produto técnico-científico:** TalkToYou — plataforma assistiva de Comunicação Aumentativa e Alternativa (CAA)  
**Autor:** Edmar Geraldo Almeida de Souza Junior  
**Instituição:** Universidade Federal de Minas Gerais (UFMG) — PPGIT / Linha de Pesquisa: Transformação Digital  
**Escopo:** Análise comparativa baseada no código-fonte do repositório (versão de runtime **1.2.0**; seed oficial **1.0.1**)  
**Entregas analisadas:** (1) Progressive Web App (HTML5/CSS3/JavaScript/IndexedDB/Service Workers); (2) Aplicativo Mobile Flutter/Dart (`applicationId` `br.com.edmar.talktoyou`, `version` `1.2.0+2`)

---

# 1. VISÃO GERAL E ARQUITETURA DO SISTEMA

## 1.1 Objetivo funcional do TalkToYou na CAA

O TalkToYou é um sistema de CAA **local-first** e **offline-first**, voltado a pessoas com restrições severas de fala e aos seus cuidadores/terapeutas. A unidade básica de interação é o **card pictográfico** (imagem + rótulo + síntese de voz e/ou áudio gravado), organizado em **prancha hierárquica** (pastas → cards).

Do ponto de vista funcional, o código implementa:

| Capacidade | Manifestação no código |
|---|---|
| Comunicação simbólica | Toque no card → sequência falada (`playSequenceFluida` no PWA; `BoardSpeechController` no Flutter) |
| Composição frasal | Pastas com `composeMode: true` antepõem o rótulo da pasta ao do card filho |
| Personalização terapêutica | Fotos, áudios, rótulos por idioma (`customLabels`), alarmes `HH:mm`, telefones de emergência |
| Vocabulário oficial | Seed sincronizado (`SEED_VERSION` / `TalkToYouVersions.seedVersion` = `1.0.1`) sem sobrescrever mídia do usuário |
| Treino pedagógico | Módulo Aprender (`TalkToYouLearning` / `LearningController`) |
| Privacidade | Persistência exclusivamente no cliente; sem backend de sincronização no repositório |
| Observabilidade local | Telemetria/diagnóstico sem PII terapêutico |

Pastas-raiz oficiais do seed (ambas as versões): `want`, `communication`, `feelings`, `food`, `drink`, `routine`, `sensory`, `emergency`, `people`, `play`.  
Pastas com composição de fala (`composeMode: true`): `want`, `feelings`, `sensory`, `emergency` (definidas em `js/dexie-setup.js`).

## 1.2 Diagrama textual da arquitetura e fluxo de dados ponta a ponta

### PWA (Vanilla JS)

```
[index.html + css/style.css]
        │  eventos DOM / History API (voltar Android)
        ▼
[js/app.js]  ← orquestrador (board, CRUD, settings, learning UI, backup)
   │    │    │    │    │
   │    │    │    │    └──► [js/telemetry-service.js] → localStorage + Dexie system_logs
   │    │    │    └───────► [js/i18n.js] → dicionários UI + SYSTEM_CARDS
   │    │    └────────────► [js/learning-service.js] → FSM CONFIG|PLAYING|SUCCESS
   │    └─────────────────► [js/audio-service.js] → Web Speech API + MediaRecorder + alarmes
   └──────────────────────► [js/dexie-setup.js] → IndexedDB "TalkToYouDB" (schema v4)
                                    │
                                    ├── items (++id, parentId, type, alarmTime)
                                    ├── logs
                                    └── system_logs

[sw.js] ← cache de shell (network-first)  |  [manifest.json] ← installável standalone
Preferências ← localStorage (idioma, grade, debounce, voz, learning, versões)
```

**Fluxo típico de comunicação:**  
`createCardElement` → `handleCardClick` → (pasta: `loadBoard(id)` | card: monta sequência `[parent?, item]`) → `playSequenceFluida` → opcionalmente `tel:` para `emergency-phone`.

**Boot:** `DOMContentLoaded` → `initializeApplication` (`js/app.js`): telemetria → binds → i18n → vozes → `registerApplicationVersion()` → `seedInitialData()` → `TalkToYouLearning.init(adapter)` → preferências de grade/debounce → `loadBoard(0)` → ocultar splash.

Ordem de scripts (`index.html`): `version` → `telemetry-service` → `dexie-setup` → `audio-service` → `pdf-service` → `i18n` → `learning-service` → `feature-help-metadata` → `app` → registro de `./sw.js`.

### Mobile (Flutter)

```
[main.dart]
  → GlobalErrorCapture.install()
  → BootstrapApp / runAppBootstrap()
       → initializeSqflite() + TalkToYouDatabase.open() → talk_to_you.db
       → SharedPreferencesRepository
       → SqfliteBoardRepository + BoardSeedBootstrapper.ensureSeeded()
       → FlutterTtsSpeechService + FileCustomAudioService + NativeImageMediaService
  → SplashScreen → ProviderScope (overrides de DI) → TalkToYouApp (Material 3 + GoRouter)

[GoRouter]
  / board | /settings | /backup | /diagnostics | /learning | /manage | /editor[/:id]
  /help | /privacy | /donation | /print-export

[features/*] domain ← usecases ← presentation (Riverpod)
       │
       ├── SQLite items (ORDER BY id ASC)
       ├── SharedPreferences (SettingsKeys.*)
       └── arquivos locais (áudio m4a, mídia em documents/)
```

**Fluxo típico de comunicação:**  
`BoardScreen` / tile → `BoardSpeechController` → debounce opcional → `BuildSpeechSequence` → `BuildSpokenPhrase` / `ResolveSpokenLabel` → TTS único **ou** `audioplayers` por parte com fallback TTS → dialer (porta; implementação padrão ainda em memória).

## 1.3 Comparativo arquitetural direto

| Dimensão | PWA | Mobile Flutter |
|---|---|---|
| Paradigma | Scripts globais em IIFE / `window.*`, sem bundler | Clean Architecture + Feature-First (`domain` / `data` / `presentation`) |
| Orquestração | Monólito UI em `js/app.js` + serviços anexos | Casos de uso explícitos + Riverpod controllers |
| Navegação | `parentId` + `pathHistory` + History API | `go_router` com rotas nomeadas |
| Persistência de prancha | Dexie / IndexedDB `TalkToYouDB` v4 | SQLite `talk_to_you.db` (schema canônico v1) |
| Preferências | `localStorage` | `shared_preferences` (chaves alinhadas ao PWA) |
| Offline de shell | Service Worker `talktoyou-cache-v1.2.0`, network-first | Binário nativo; assets empacotados |
| Seed | `SYSTEM_SEED_ITEMS` embutido em `dexie-setup.js` | `assets/seed/official_seed.json` + `SystemSeedSynchronizer` |
| Áudio customizado | `audioBlob` (Blob) no IndexedDB | Caminho de arquivo (`audio` / `audioPath`) em disco |
| Alarmes | Monitor ativo `setInterval` 15 s + overlay TTS | Porta `AlarmScheduler`; default `InMemoryAlarmScheduler` (sem disparo em background) |
| Telefone emergência | `tel:` no fluxo do card | `PhoneDialController` + `DialerService` (default in-memory) |
| Versões | `js/version.js`: app `1.2.0`, seed `1.0.1`, schema `4` | `TalkToYouVersions` + `pubspec` `1.2.0+2`, schema `1` |

**Conclusão arquitetural:** o Mobile **não copia** o JavaScript; reimplementa o contrato funcional do PWA com limites explícitos (ports/adapters). A paridade de produto é forte na prancha, TTS, i18n, seed, learning e reset; a divergência principal está em **alarmes nativos** e **discagem**, ainda stubados no Flutter.

---

# 2. MECANISMOS DE COMUNICAÇÃO ASSISTIVA E EXPERIÊNCIA DO USUÁRIO (IHC)

## 2.1 Estruturação e renderização do catálogo de cards/pranchas

### Modelo de item (contrato compartilhado)

Campos relevantes (PWA documentado em `js/dexie-setup.js`; Flutter em `BoardItem` / `TalkToYouSchema`):

- `id`, `parentId` (raiz = `0`)
- `type`: `folder` | `card` | `emergency-phone`
- `label`, `image`, áudio (`audioBlob` vs `audio`/`audioPath`)
- `alarmTime`, `telephone`
- `composeMode` (pastas), `systemKey`, `isSystem`, `emoji`
- `customLabels` / `customLabelsUpdatedAt` (sobrescrita por idioma)

### Seed e sincronização

Ambas as versões sincronizam o catálogo oficial apenas quando a versão instalada difere de `1.0.1` (PWA: `installed_seed_version` / `talktoyou_seed_version`; Mobile: `talktoyou_applied_seed_version`, com legado `installed_seed_version`). A sincronização:

1. cria pastas e depois cards;
2. atualiza metadados oficiais com segurança;
3. **não** sobrescreve foto, áudio, rótulos customizados, telefone ou alarme já personalizados pelo usuário.

Placeholders visuais: SVG data-URL com emoji (PWA: `getPlaceholderImage`) ou emoji tipográfico (~44 pt) quando não há foto (Flutter).

### Renderização da grade

| Aspecto | PWA | Flutter |
|---|---|---|
| Função/classe | `loadBoard(parentId)` → `createCardElement` | `BoardScreen` + `_BoardGrid` + `BoardItemTile` |
| Consulta | `db.items.where("parentId").equals(parentId)` | `getChildren` → `ORDER BY id ASC` |
| Card virtual Aprender | id `learning-module-folder` na raiz (não persiste) | tile virtual no índice 0 da raiz quando habilitado |
| Rótulo exibido | `customLabels[lang]` → `translateSystemCard(systemKey)` → `label` | `ResolveItemLabel` (mesma prioridade) |
| Grade | CSS `--grid-cols` / `--card-min-width`; opções `auto|2|3|4|5` | `SliverGridDelegateWithMaxCrossAxisExtent(180)` (auto) ou `FixedCrossAxisCount` |
| Preferência | `talktoyou_grid_pref` (default `auto`) | mesma chave (`SettingsKeys.gridSize`) |
| Auto (PWA) | `auto-fill`, `--card-min-width: 140px` (120px &lt; 380px) | `maxCrossAxisExtent: 180`, spacing 12, aspect 0.82 |

Emergência na UI Mobile: borda de erro + badge de telefone; pastas e áudio customizado recebem badges específicos.

## 2.2 Camada de síntese de voz e áudios customizados

### PWA — `js/audio-service.js`

| Função | Comportamento |
|---|---|
| `speakText(text, callback)` | `SpeechSynthesisUtterance`; `lang` de `getSpeechLanguage()`; `rate=1.0`, `pitch=1.1` fixos no utterance; voz de `localStorage.talktoyou_voice` |
| `playSequenceFluida(items)` | Se todos TTS: junta rótulos (pasta só se `composeMode`) em uma utterance; senão sequencia Blob/`Audio` com fallback TTS |
| `toggleRecording` | `getUserMedia` + `MediaRecorder` (`audio/webm` ou `audio/ogg`) → `recordedAudioBlob` persistido no item |
| `playCardAudio` | Reprodução com trava `isPlaying` |

Chaves `talktoyou_rate` / `talktoyou_pitch` existem no reset/fábrica, mas **não** são lidas por `speakText` no PWA atual (legado).

### Flutter — ports nativos

| Porta | Implementação de bootstrap |
|---|---|
| `SpeechService` | `FlutterTtsSpeechService` (`flutter_tts`) |
| `CustomAudioService` | `FileCustomAudioService` + `audioplayers` |
| Gravação | `NativeAudioRecordingService` (`record`) → `{documents}/talktoyou/audio/card_audio_{ms}.m4a` (AAC-LC) |
| Imagem | `NativeImageMediaService` → compressão **300×300 JPEG q70** → data URL |

Orquestração (`BoardSpeechController` em `speech_providers.dart`):

1. debounce opcional (`kDebounceWindow` = **1200 ms**);
2. `BuildSpeechSequence` — se pasta pai com `composeMode` → `[parent, item]`, senão `[item]`;
3. se nenhuma parte tem `audioPath` → uma chamada TTS com `voiceName`, `rate`, `pitch` (defaults **1.0** / **1.1**, ajustáveis 0.5–2.0 na Settings);
4. senão, por parte: arquivo local; falha → fallback TTS.

## 2.3 Acessibilidade motora

| Mecanismo | PWA | Flutter |
|---|---|---|
| Proteção a toques repetidos | Preferência `talktoyou_debounce` (default **off** = `"false"`). Se on: ignora enquanto `isBusy`; após fala do card, libera em **1200 ms** (`handleCardClick`). Pastas liberam imediatamente. | Mesma chave; janela `kDebounceWindow = Duration(milliseconds: 1200)` no `BoardSpeechController` |
| Dimensionamento de alvo | Grade 2–5 colunas aumenta área tocável; CSS `--card-min-width: 140px`; imagem `aspect-ratio: 1/1`; `:active` scale 0.92 (respeita `prefers-reduced-motion`) | Células da grade (`InkWell`); auto com `maxCrossAxisExtent: 180`. Não há constante tipada `minTouchTarget=48`, embora a intenção de produto seja alinhada a alvos amplos |
| Feedback pressionado | Escala CSS | Ripple Material |
| Locks no Aprender | `boardInputLocked`, `processingClick` | fase `playing`/`success` + validação no controller |

Não há biblioteca externa de throttle; o padrão é **estado de ocupação + janela temporal fixa**.

## 2.4 Internacionalização (i18n)

### Idiomas suportados

`pt-BR` (default), `en-US`, `es-ES` — chave `talktoyou_language` nas duas versões.

### PWA — `js/i18n.js`

- `TRANSLATIONS[lang]`: strings de UI aninhadas (`menu.*`, `learning.*`, `factoryReset.*`, …)
- `SYSTEM_CARDS[systemKey][lang]`: rótulos oficiais dos pictogramas (~144 chaves)
- API `window.TalkToYouI18n`: `t`, `applyTranslations`, `changeLanguage`, `translateSystemCard`, …
- Alternância: persiste idioma → aplica `[data-i18n*]` → dispara `talktoyou:language-changed` → `app.js` recarrega a prancha
- Resolução inicial: preferência salva → `navigator.language` normalizado → `pt-BR`
- Cada locale aponta `voiceLang`, `helpPage`, `privacyPage`

### Flutter

- `LanguageCode` (`shared/domain/value_objects/language_code.dart`)
- UI: `AppStrings` + `AppStringsCatalog.of(language)` via `appStringsProvider`
- Cards: `ResolveItemLabel` + `OfficialCardTranslations`
- `TalkToYouApp` define `locale` + delegates `flutter_localizations`
- Conteúdo de ajuda/privacidade/doação: `SupportContentCatalog`

---

# 3. MÓDULO PEDAGÓGICO E ESTEIRA DE APRENDIZAGEM MULTIMODAL

## 3.1 Lógica e máquina de estados

**Achado crítico da análise de código:** não existem três FSMs nomeadas (“pareamento”, “identificação simbólica”, “formação frasal”) como módulos separados. Há **uma** máquina de estados do jogo Aprender, cujo modo pedagógico é derivado do flag `composeMode` da pasta selecionada.

### Fases (ambas as versões)

```
CONFIG  →  PLAYING  →  SUCCESS  →  (volta a CONFIG)
```

- PWA: `PHASE` em `js/learning-service.js` (`config` | `playing` | `success`)
- Flutter: `LearningPhase` em `learning_phase.dart`; UI em `LearningScreen`; estado em `LearningController`

### Mapeamento pedagógico efetivo

| Condição da pasta | Sequência correta | Instrução típica | Leitura IHC / pedagógica |
|---|---|---|---|
| `composeMode === true` (`want`, `feelings`, `sensory`, `emergency`) | `[pasta.id, filho.id]` | “Monte a frase: {pasta} + {filho}” | Formação frasal progressiva (categoria + símbolo) |
| `composeMode === false` | `[filho.id]` | “Monte a frase: {filho}” | Identificação simbólica / pareamento alvo–rótulo |

### Montagem do tabuleiro

1. Sorteio de um filho elegível na pasta.
2. Até **3 distratores** (`DISTRACTOR_COUNT` / `kLearningDistractorCount = 3`) de outras pastas.
3. Embaralhamento (`Math.random` / `Random.shuffle`).
4. Em modo composição, a pasta pai entra no tabuleiro junto com alvo e distratores.

Habilitação: `learning_module_enabled` (`"true"`), com migração do legado `talktoyou_learning_enabled`. Pasta selecionada: `selected_learning_folder`. Atalho na raiz só aparece com o módulo ligado (Settings).

## 3.2 Feedback multissensorial

| Evento | PWA | Flutter |
|---|---|---|
| Enunciado do desafio | `playPreparedChallengeAudio()` após pintar UI | fala da sequência do desafio no controller |
| Toque em card | reproduz áudio/TTS do card | idem via serviços de speech/áudio |
| Erro de sequência | limpa `userSequence` + TTS `learning.feedback.retry` | reset da sequência + TTS “Vamos tentar de novo.” |
| Acerto completo | lock + “Muito bem!” + fase SUCCESS → CONFIG | fase `success` + “Muito bem!” |
| Travas anti-clique | `boardInputLocked` / `processingClick` | só aceita input em `LearningPhase.playing` |

O reforço é **auditivo (TTS)** e **visual (mudança de fase / containers de cor na UI Flutter)**; não há haptics dedicados no código analisado.

## 3.3 Segurança e segregação de cards de emergência/críticos

### Metadado

No PWA, `isEmergency: true` é atribuído quando `systemKey === "emergency"` (pasta Emergência) em `ensureSystemItem`.

### Regras reais no Aprender

| Regra | PWA | Flutter |
|---|---|---|
| Alvos/distratores | Apenas `type === "card"` (`fetchChildCardsForLearning` / distractors) | Qualquer item `!isFolder` — **inclui** `emergency-phone` |
| `emergency-phone` | Fora do pool (não é `card`) | Elegível se estiver entre filhos/não-pastas |
| Cards pictográficos sob Emergência | Podem ser alvo (pasta Emergência) ou distratores | Idem para não-pastas |
| Blacklist explícita `isEmergency` no Learning | **Não** | **Não** |

### Comunicação de emergência fora do jogo

- PWA: após fala, pode abrir `tel:` para `emergency-phone`.
- Flutter: `SanitizePhoneNumber` + `PhoneDialController`; número ausente → snackbar `emergencyMissingPhone`. A implementação default do `DialerService` ainda é in-memory (porta preparada para wiring nativo).

**Implicação para a banca:** a “segregação lógica” de emergência no treino é **parcial e assimétrica** entre PWA e Mobile; o reforço de segurança está mais no **tipo** do item e no fluxo de discagem do que em um filtro pedagógico dedicado.

---

# 4. INTELIGÊNCIA CONTEXTUAL LEVE E FUNCIONAMENTO OFFLINE-FIRST

## 4.1 Privacidade por Design

Princípios observados no código:

1. **Sem servidor de sincronização** de prancha, fotos, áudios ou cadastros.
2. Mídia sensível permanece no cliente (IndexedDB Blobs / arquivos em `documents`).
3. Telemetria PWA (`js/telemetry-service.js`): buffer circular **MAX_LOGS = 30**, apenas error/warn; allowlist de meta (`itemId`, `error`, `stack`, …) **sem** rótulos terapêuticos, contatos ou mídia.
4. Diagnóstico Flutter: `DiagnosticLogStore` (máx. **50** erros) em `talktoyou_diagnostic_errors.json` no diretório de suporte do app; exportação local (`share_plus` / Downloads via channel Android).
5. Backup/exportação é **iniciativa do usuário** (arquivo JSON / PDF de prancha), não telemetria remota.
6. Factory reset apaga preferências, mídia e reseed — controle explícito do cuidador.

## 4.2 Persistência local

### PWA

| Camada | Tecnologia | Conteúdo |
|---|---|---|
| Prancha | IndexedDB via Dexie (`TalkToYouDB`) | `items` (v2+), `logs` (v3), `system_logs` (v4) |
| Preferências / métricas | `localStorage` | idioma, grade, debounce, voz, learning, versões, `talktoyou_telemetry_metrics`, `talktoyou_system_logs` |
| Shell offline | Cache API (`sw.js`) | HTML/JS/CSS/ajuda/ícones — **não** a prancha |
| Estratégia SW | Network-first em GET; fallback `caches.match` | Atualiza cache em sucesso de rede |

### Flutter

| Camada | Tecnologia | Conteúdo |
|---|---|---|
| Prancha | SQLite (`sqflite`) `talk_to_you.db` | tabela `items` com índices `parent_id`, `type`, `alarm_time` |
| Preferências | `shared_preferences` | mesmas chaves semânticas do PWA |
| Áudio/imagem | sistema de arquivos (`path_provider`) | m4a + data URLs JPEG |
| Diagnóstico | JSON em app support | erros locais |

**Nota:** não há Hive no `pubspec.yaml`; a persistência estruturada é SQLite + SharedPreferences + arquivos.

## 4.3 Predição contextual, rotinas e alarmes

### O que o código implementa

**Alarmes por card (`alarmTime` = `HH:mm`):**

| | PWA | Flutter |
|---|---|---|
| Persistência | campo indexado no Dexie | coluna `alarm_time` + validação `AlarmTime.tryParse` |
| Disparo | `setInterval(..., 15000)` em `audio-service.js`; dedup por minuto `YYYY-MM-DD-HH:mm`; fila serial; overlay + TTS “Hora de / Time to / Hora de” + rótulo | `BoardCrudController._syncAlarm` → `AlarmScheduler`; **default `InMemoryAlarmScheduler`** (mapa em RAM, sem overlay/background) |
| Permissões Android | N/A (aba do browser) | Manifest declara `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`, `RECEIVE_BOOT_COMPLETED` (preparação; wiring nativo pendente) |

**Pasta `routine`:** vocabulário de rotina diária no seed (ex.: `routine_acordar` com exemplo `alarmTime: "06:20"`). Não há motor de agenda autônomo além do campo de alarme por card.

### O que o código **não** implementa (importante para não superestimar a “inteligência”)

- Contadores de uso por card  
- Reordenação dinâmica da prancha por frequência ou horário  
- Chamadas a APIs de nuvem / LLM / ranking remoto  

A “inteligência contextual leve” verificável no repositório reduz-se a:

1. composição frasal por `composeMode`;
2. prioridade de rótulo (`customLabels` → tradução oficial → `label`);
3. prioridade áudio gravado &gt; TTS;
4. alarmes temporais locais (completos no PWA; porta aberta no Flutter);
5. seleção aleatória de alvo/distratores no Aprender.

A ordem da prancha permanece estável (`id` / ordem de inserção), não preditiva.

---

# 5. MATRIZ TÉCNICA COMPARATIVA

| Quesito | PWA (Web) | Mobile (Flutter) |
|---|---|---|
| **Stack tecnológica** | HTML5, CSS3, JS ES5+/IIFE, Dexie, jsPDF, Web Speech API, MediaRecorder, Service Worker, Web App Manifest | Dart 3.12+, Flutter Material 3, Riverpod 3.3, GoRouter 17, sqflite, shared_preferences, flutter_tts, audioplayers, record, image_picker, flutter_image_compress, share_plus, device_info_plus, package_info_plus |
| **Dependências principais** | Vendors locais: `js/vendor/dexie.min.js`, `jspdf.umd.min.js` | Declaradas em `mobile/pubspec.yaml`; ícones via `flutter_launcher_icons` |
| **Gerenciamento de estado** | Variáveis de módulo + DOM; learning com objeto `gameState`; preferências em `localStorage` | Riverpod (`Provider`/`Notifier`); overrides no bootstrap; invalidação após reset |
| **Ciclo de vida** | `DOMContentLoaded` → splash ~4 s; SW install/activate; History API back | `main` → captura global de erros → bootstrap DB/prefs/seed → Splash → `TalkToYouApp`; rotas GoRouter |
| **Armazenamento offline** | IndexedDB (prancha) + localStorage (prefs) + Cache API (shell) | SQLite + SharedPreferences + FS; app instalável nativo |
| **Acesso a hardware — áudio** | Mic via `getUserMedia`; TTS browser-dependent | Mic nativo (`RECORD_AUDIO`); TTS engine do SO; playback `audioplayers` |
| **Acesso — armazenamento** | Quotas do browser / IndexedDB | Diretórios app + Downloads (diagnóstico Android via MethodChannel) |
| **Acesso — alarmes** | Polling 15 s na aba ativa | Porta pronta; scheduler real ainda não ligado; permissões Android já declaradas |
| **Acesso — telefone** | Intent `tel:` | Porta `DialerService` (in-memory por default) |
| **Desempenho percebido** | Depende do browser/dispositivo; TTS e MediaRecorder variáveis; SW network-first favorece atualização | Startup nativo; grade Sliver; compressão de imagem previsível; APK release ~58 MB |
| **Portabilidade** | Qualquer browser moderno + instalável PWA; ajuda/privacidade em HTML trilíngue | Android prioritário (`minSdk 26`, `targetSdk/compileSdk 36`); estrutura Flutter permite iOS/desktop com plugins |
| **Manutenibilidade** | Baixo formalismo estrutural; alto acoplamento em `app.js`; evolução rápida de UI web | Camadas e usecases testáveis (suite com dezenas de testes unit/widget); maior custo de wiring de ports |
| **Paridade funcional (1.2.0)** | Referência de produto | Alta na prancha/TTS/i18n/learning/backup/reset; lacunas em alarme background e dialer nativo |
| **Observabilidade** | `TalkToYouTelemetry`: métricas `bootMs`, `dbSeedMs`, `loadBoardMs`, `itemsCount` | `DiagnosticLogStore` + export; channel `br.com.edmar.talktoyou/diagnostics` |

---

# 6. DIRETRIZES TÉCNICAS PARA OS ENSAIOS DE CAMPO E TESTES DE USABILIDADE

## 6.1 Variáveis e métricas técnicas já instrumentáveis ou prontas para coleta

### Já presentes no PWA (`TalkToYouTelemetry` / `talktoyou_telemetry_metrics`)

| Métrica | Significado operacional |
|---|---|
| `bootMs` | Tempo de inicialização até prontidão da aplicação |
| `dbSeedMs` | Custo de sincronização/seed do vocabulário oficial |
| `loadBoardMs` | Latência de carregamento de uma prancha (`parentId`) |
| `itemsCount` | Volume do catálogo local (baseline de complexidade da prancha) |
| Buffer de erros (máx. 30) | Estabilidade em campo sem expor PII |

### Já presentes / alinháveis no Flutter

| Fonte | Uso em ensaio |
|---|---|
| `DiagnosticLogStore` (máx. 50) | Falhas de TTS, mídia, DB em dispositivos reais |
| `device_info_plus` / `package_info_plus` | Estratificar amostra por aparelho/versão |
| Exportação de diagnóstico | Pacote de evidências pós-sessão (cuidador/terapeuta) |

### Métricas de IHC recomendadas (coleta assistida ou instrumentação futura)

| Variável | Operacionalização sugerida | Âncora no código |
|---|---|---|
| Tempo de tarefa comunicativa | Cronometrar do toque inicial à conclusão da fala da sequência | `playSequenceFluida` / `BoardSpeechController` |
| Taxa de erro de toque | Toques ignorados com debounce on + toques em card errado no Aprender | `talktoyou_debounce`, `userSequence` vs `correctSequenceIds` |
| Latência estímulo–resposta | Δt entre `pointerdown`/`onTap` e início do áudio | hooks em audio-service / speech controller |
| Acurácia do Aprender | acertos / (acertos+erros) por pasta e por `composeMode` | `LearningController` / `handleBoardClick` |
| Calibração de alvo motor | Comparar grades `2` vs `auto` vs `5` em mesma tarefa | `talktoyou_grid_pref` |
| Efetividade de alarme (PWA) | Disparos percebidos vs `alarmTime` agendado; atraso máx. ~15 s do polling | `setInterval` 15000 |
| Preferência multimodal | Uso de áudio gravado vs TTS puro | presença de `audioBlob` / `audioPath` |
| Carga cognitiva de i18n | Tempo para localizar card após troca `pt-BR`↔`en-US`↔`es-ES` | `changeLanguage` / `ResolveItemLabel` |

**Sobre “acurácia da predição”:** como **não há** algoritmo de reordenação preditiva no repositório, essa métrica só se aplica hoje a: (a) acerto da sequência do Aprender; (b) acerto temporal de alarmes; (c) hipóteses futuras de ranking — não a um motor já implantado.

## 6.2 Pontos de calibração identificados no código (refatoração guiada por fonoaudiólogos e cuidadores)

| Ponto | Local | Por que calibra feedback clínico |
|---|---|---|
| Janela de debounce **1200 ms** | `app.js` / `kDebounceWindow` | Ajustar a perfis com tremor, perseveração ou atraso motor |
| Defaults TTS rate/pitch **1.0 / 1.1** | PWA fixo; Flutter editável 0.5–2.0 | Alinhar inteligibilidade e preferência familiar; considerar ler rate/pitch também no PWA |
| Grade default `auto` (140 px / 180 px) | CSS / `SliverGridDelegate` | Ensaio A/B de tamanho de alvo com diferentes idades/habilidades motoras |
| `DISTRACTOR_COUNT = 3` | learning-service / `BuildLearningChallenge` | Modular carga cognitiva do treino (2–5 distratores) |
| Pastas `composeMode` | seed `want`, `feelings`, `sensory`, `emergency` | Decidir clinicamente quais categorias exigem frase vs identificação isolada |
| Filtro de emergência no Aprender | assimetria PWA (`card` only) vs Flutter (`!isFolder`) | Unificar política: excluir `emergency-phone` e, se desejado, pasta Emergência do treino |
| Polling de alarme 15 s | `audio-service.js` | Aceitável para rotina; inadequado para precisão clínica &lt;15 s — candidato a Alarm API / workmanager no Mobile |
| Wiring `InMemoryAlarmScheduler` / `InMemoryDialerService` | `board_providers.dart` | Prioridade de paridade funcional antes de ensaios que dependam de rotina e emergência no Android |
| Seed sync não destrutivo | `ensureSystemItem` / `SystemSeedSynchronizer` | Garante continuidade terapêutica entre versões — métrica qualitativa de confiança do cuidador |
| Factory reset | `restoreFactoryDefaults` / `AppDataResetService.resetTotal` | Protocolo de limpeza entre participantes de estudo (estado conhecido) |
| Telemetria sem PII | allowlist de meta | Base ética/LGPD para logs de ensaio; expandir apenas com consentimento e variáveis agregadas |
| Ausência de ranking por uso | ordem `id ASC` | Se fonoaudiólogos pedirem “cards mais usados no topo”, será **nova** feature — ponto de pesquisa, não ajuste de parâmetro existente |

### Protocolo sugerido de ensaio (encaixe técnico)

1. **Baseline de dispositivo:** exportar diagnóstico + anotar `grid`, `debounce`, idioma, learning on/off.  
2. **Tarefas CAA:** solicitar necessidades (`want`+filho), emoção, rotina com alarme (PWA), emergência (ambiente controlado).  
3. **Tarefas Aprender:** uma pasta `composeMode=true` e uma `false`; registrar acertos/erros e tempo até SUCCESS.  
4. **Condições motoras:** repetir tarefa crítica com debounce off/on e grades 2 vs 5.  
5. **Pós-sessão:** factory reset entre participantes ou restore de backup padronizado; preservar apenas métricas agregadas consentidas.

---

## Referências internas de código (índice rápido)

| Tema | PWA | Mobile |
|---|---|---|
| Versões | `js/version.js` | `lib/core/version/talk_to_you_versions.dart`, `pubspec.yaml` |
| Seed / DB | `js/dexie-setup.js` | `lib/core/database/*`, `board_seed_bootstrapper.dart`, `system_seed_synchronizer.dart` |
| Board / fala | `js/app.js`, `js/audio-service.js` | `board_screen.dart`, `speech_providers.dart`, usecases `build_speech_sequence.dart` |
| i18n | `js/i18n.js` | `app_strings_catalog.dart`, `language_code.dart` |
| Learning | `js/learning-service.js` | `build_learning_challenge.dart`, `learning_providers.dart`, `learning_screen.dart` |
| Offline shell | `sw.js`, `manifest.json` | binário + assets |
| Diagnóstico | `js/telemetry-service.js` | `lib/core/diagnostics/*` |
| Reset | `restoreFactoryDefaults` / `restoreFactoryBoard` | `app_data_reset_service.dart` |
| Settings keys | `localStorage` `talktoyou_*` | `SettingsKeys` em `settings_providers.dart` |

---

*Documento gerado a partir da inspeção direta do repositório TalkToYou. Afirmações sobre lacunas (alarmes/dialer no Flutter; ausência de ranking preditivo; assimetria de filtros no Aprender) refletem o estado do código analisado na versão 1.2.0 / seed 1.0.1 e devem ser revalidadas se o código evoluir.*
