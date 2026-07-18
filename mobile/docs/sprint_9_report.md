# Sprint 9 — Relatório Técnico

## Objetivo

Preservar a portabilidade de dados entre PWA e mobile com exportação/importação
JSON v3, validação antes de substituir dados, rollback lógico em falha e limpeza
da prancha para o seed oficial.

## Escopo entregue

- **Backup JSON v3**
  - `BoardBackupService.exportToJson` gera envelope compatível:
    `app: "TalkToYou"`, `version: 3`, `appVersion`, `seedVersion`,
    `dbSchemaVersion`, `exportedAt`, `language` e `items`.
  - Itens exportam `id`, `parentId`, `type`, `label`, `image`, `audioPath`,
    `alarmTime`, `telephone`, `composeMode`, `systemKey`, `isSystem`,
    `customLabels` e `emoji`.
- **Importação segura**
  - Aceita envelope TalkToYou v3, objeto legado com `items[]` e array legado.
  - Valida JSON, versão, quantidade máxima, campos obrigatórios, tipos, ids
    duplicados e hierarquia (`parentId` deve apontar para pasta existente).
  - Mantém compatibilidade funcional com o PWA; áudio web em
    `audioBlobBase64` é aceito como referência de áudio no mobile.
- **Rollback**
  - `BoardBackupController.importJson` tira snapshot antes da substituição.
  - Se `replaceAll` falhar, restaura o snapshot e revalida a UI.
- **Limpeza**
  - `resetToSeed` restaura a prancha oficial inicial.
- **UI**
  - Nova tela `BackupScreen` com exportar JSON, copiar JSON, importar JSON
    colado e restaurar prancha padrão.
  - Rota `/backup` e entrada em `Configurações`.

## Decisões de arquitetura

- O parser/serializador ficou em serviço puro (`BoardBackupService`), testável
  sem Flutter e sem repositório.
- A substituição total de dados ficou no contrato `BoardRepository` por meio de
  `replaceAll` e `resetToSeed`; isso prepara a futura implementação SQLite.
- O fluxo visual usa JSON colado/exibido enquanto seletor nativo de arquivos e
  armazenamento externo aguardam plugins. A troca futura não altera serviço,
  repositório ou testes de domínio.
- Alarmes são ressincronizados após importação/reset com o `AlarmScheduler`
  substituível.

## Critérios de aceite

- Mobile importa backup web v3: **concluído** via envelope v3 e campos do PWA.
- Web importa backup mobile compatível: **concluído** com envelope v3 e `items`
  serializados em formato aceito pelo PWA; áudio mobile segue como `audioPath`.
- Rollback funciona em erro: **concluído** e coberto por teste com repositório
  que falha durante `replaceAll`.

## Sprints restantes

- Sprint 10 — Conteúdo auxiliar e PDF.
- Sprint 11 — Módulo Aprender.

## Arquivos principais

- `mobile/lib/features/backup/data/board_backup_service.dart` (novo)
- `mobile/lib/features/backup/presentation/backup_screen.dart` (novo)
- `mobile/lib/features/backup/presentation/providers/backup_providers.dart` (novo)
- `mobile/lib/features/board/domain/repositories/board_repository.dart`
- `mobile/lib/features/board/data/repositories/seed_board_repository.dart`
- `mobile/lib/app/app_router.dart`
- `mobile/lib/features/settings/presentation/settings_screen.dart`
- `mobile/test/features/backup/data/board_backup_service_test.dart` (novo)
- `mobile/test/features/backup/presentation/board_backup_controller_test.dart` (novo)
- `mobile/test/features/backup/presentation/backup_widget_test.dart` (novo)
- `mobile/integration_test/app_smoke_test.dart`
- `docs/talktoyou-mobile-migration-plan.md`

## Qualidade

- `dart format`: aplicado.
- `flutter analyze`: sem problemas.
- `flutter test`: 84 testes passando.
- `flutter test integration_test -d windows`: 7 testes passando.

## Pendências para ambiente com plugins

- Conectar seletor nativo de arquivos para escolher/importar `.json`.
- Salvar exportação diretamente em arquivo pelo mecanismo nativo da plataforma.
- Evoluir áudio mobile para arquivo/blob exportável quando o serviço de mídia
  persistente for conectado.
