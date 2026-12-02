/**
 * @file arquitetura_fluxos.md
 * @project TalkToYou - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description diagramas de fluxo (Etapas 6–7) do PWA e do Mobile
 * @motivation Facilitar onboarding de desenvolvedores sem alterar o código de produção.
 */

# Fluxos e Diagramas — TalkToYou

## Glossário mínimo (CAA)

| Termo | Significado |
| :--- | :--- |
| Prancha / Board | Grade de pastas e cards tocáveis |
| Card | Item de comunicação (texto + imagem + voz) |
| Pasta / Folder | Agrupa cards; pode usar `composeMode` |
| Seed | Vocabulário oficial versionado |
| Aprender / Learning | Atividade guiada com distratores |
| local-first | Dados só no aparelho |

---

## Bootstrap PWA

```text
index.html
   │
   ├─ version.js          → TalkToYouVersion
   ├─ telemetry-service   → TalkToYouTelemetry
   ├─ dexie-setup         → db + seed
   ├─ audio / pdf / i18n / learning
   └─ app.js
          │
          ▼
     boot → loadBoard(0)
          │
          ├─ preferências (idioma, grid, debounce, learning_module_enabled)
          └─ card virtual Aprender (se toggle ON)
```

## Clique na prancha (PWA / Mobile — conceito)

```text
Toque no item
   │
   ├── folder     → navegar parentId
   ├── card       → TTS ou áudio custom (+ composeMode se pasta pai)
   ├── phone      → tel: / discador
   └── learning-* → FSM Aprender
```

## Módulo Aprender

```text
learning_module_enabled?
   │ não → ocultar card
   │ sim
   ▼
Card virtual na raiz
   ▼
CONFIG (escolher pasta) → PLAYING (sequência) → SUCCESS / retry
```

## Bootstrap Mobile

```text
main.dart
   ▼
BootstrapApp
   ├─ SplashScreen
   ├─ AppBootstrap (SQLite, seed, serviços nativos)
   ├─ GlobalErrorCapture
   └─ ProviderScope overrides
          ▼
     TalkToYouApp + GoRouter
          ▼
     BoardScreen (/)
```

## Diagnóstico local (ambos)

```text
Erro / evento técnico
   │
   ▼
Buffer circular (sem PII)
   │
   ▼
Modal / DiagnosticsScreen
   │
   ├── Copiar
   ├── Compartilhar
   └── Exportar TXT
```

## Backup

```text
Export → JSON v3 (items + versões)
Import → validar → substituir com rollback em falha
```
