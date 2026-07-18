# Sprint 7 — Relatório Técnico

## Objetivo

Substituir os timers web por um mecanismo mobile robusto de alarmes e permitir
configurar a voz preferida (nome, velocidade e tom), aplicando essas preferências
ao TTS. Segue o padrão de portas substituíveis, já que os plugins nativos
(agendamento em background e TTS) continuam bloqueados no ambiente atual.

## Escopo entregue

- **Alarmes**
  - Value object `AlarmTime` com validação/normalização de `HH:mm` (24h).
  - Campo de alarme no editor, exibido apenas para cards, com validação de formato.
  - Persistência de `alarmTime` somente para cards (limpo em pasta/emergência).
  - Porta `AlarmScheduler` com implementação substituível `InMemoryAlarmScheduler`.
  - Sincronização automática no CRUD: criar/editar agenda ou cancela; excluir cancela.
- **Configurações de voz**
  - `AppSettings` estendido com `voiceName`, `speechRate` (padrão 1.0) e
    `speechPitch` (padrão 1.1), alinhados às chaves do PWA
    (`talktoyou_voice`, `talktoyou_rate`, `talktoyou_pitch`).
  - Persistência via `SettingsController` (carregar, salvar e limpar voz).
  - Seção "Voz" na tela de configurações: campo de voz, sliders de velocidade e
    tom, e botão "Testar voz".
  - Contrato `SpeechService.speak` estendido com `voiceName`/`rate`/`pitch`; o
    controller de fala aplica as preferências persistidas em cada acionamento do TTS.

## Decisões de arquitetura

- Agendamento e configuração de voz ficam atrás de portas (`AlarmScheduler`,
  `SpeechService`), permitindo trocar por plugins nativos
  (ex.: `flutter_local_notifications`/`android_alarm_manager_plus` e
  `flutter_tts`) sem alterar domínio ou UI.
- O disparo real do alarme em background e a UI de parar/confirmar dependem do
  plugin nativo; a camada atual valida horário, agenda/cancela e mantém a fila
  em memória, cumprindo os critérios verificáveis sem plugin.
- O botão "Salvar" do editor foi movido para o rodapé fixo (`bottomNavigationBar`),
  garantindo acessibilidade e visibilidade mesmo com formulários mais longos.

## Sprints restantes

- Sprint 8 — Internacionalização.
- Sprint 9 — Backup, restauração e limpeza.
- Sprint 10 — Conteúdo auxiliar e PDF.
- Sprint 11 — Módulo Aprender.

## Arquivos criados ou modificados

- `mobile/lib/features/board/domain/value_objects/alarm_time.dart` (novo)
- `mobile/lib/core/platform/in_memory_alarm_scheduler.dart` (novo)
- `mobile/lib/core/platform/platform_services.dart`
- `mobile/lib/core/platform/in_memory_speech_service.dart`
- `mobile/lib/features/board/domain/entities/board_item_draft.dart`
- `mobile/lib/features/board/data/repositories/seed_board_repository.dart`
- `mobile/lib/features/board/presentation/providers/board_providers.dart`
- `mobile/lib/features/board/presentation/providers/speech_providers.dart`
- `mobile/lib/features/board/presentation/board_item_editor_screen.dart`
- `mobile/lib/features/settings/domain/entities/app_settings.dart`
- `mobile/lib/features/settings/presentation/providers/settings_providers.dart`
- `mobile/lib/features/settings/presentation/settings_screen.dart`
- `mobile/test/features/board/domain/value_objects/alarm_time_test.dart` (novo)
- `mobile/test/features/board/presentation/board_alarm_controller_test.dart` (novo)
- `mobile/test/features/board/presentation/board_speech_controller_test.dart`
- `mobile/test/features/board/data/repositories/seed_board_repository_test.dart`
- `mobile/test/features/board/presentation/board_crud_widget_test.dart`
- `mobile/test/features/settings/presentation/settings_controller_test.dart`
- `mobile/test/features/settings/presentation/settings_voice_widget_test.dart` (novo)
- `mobile/integration_test/app_smoke_test.dart`
- `docs/talktoyou-mobile-migration-plan.md`

## Qualidade

- `dart format`: aplicado.
- `flutter analyze`: sem problemas.
- `flutter test`: 66 testes passando (unitários + widget).
- `flutter test integration_test -d windows`: 5 testes passando.

## Critérios de aceite

- Horários de alarme são validados (`HH:mm`) e agendados/cancelados de forma
  determinística conforme criação, edição e exclusão do card — verificado por testes.
- A voz preferida (nome, velocidade e tom) é persistida e aplicada ao TTS — verificado por testes.
- O disparo em background e a UI de parar/confirmar ficam prontos para conexão do
  plugin nativo sem mudança de domínio/UI (limitação de ambiente documentada).

## Pendências para ambiente com plugins

- Conectar `flutter_tts` (voz nativa) e o agendador nativo de alarmes/notificações.
- Implementar a notificação/overlay de disparo com ação de parar/confirmar e fila
  no mesmo minuto, reutilizando `AlarmScheduler`.
