# Sprint 6 — Relatório Técnico

## Objetivo

Implementar cards de telefone/emergência com segurança: o card fala e abre o
discador, número vazio não tenta ligar e o visual diferencia o card.

## Sprints restantes

- Sprint 7 — Alarmes e configurações de voz.
- Sprint 8 — Internacionalização.
- Sprint 9 — Backup, restauração e limpeza.
- Sprint 10 — Conteúdo auxiliar e PDF.
- Sprint 11 — Módulo Aprender.

## Arquivos criados ou modificados

- `mobile/lib/features/board/domain/entities/board_item_draft.dart`
- `mobile/lib/features/board/domain/usecases/sanitize_phone_number.dart` (novo)
- `mobile/lib/core/platform/in_memory_dialer_service.dart` (novo)
- `mobile/lib/features/board/data/repositories/seed_board_repository.dart`
- `mobile/lib/features/board/presentation/providers/phone_providers.dart` (novo)
- `mobile/lib/features/board/presentation/board_screen.dart`
- `mobile/lib/features/board/presentation/board_item_editor_screen.dart`
- `mobile/lib/features/board/presentation/manage_board_screen.dart`
- `mobile/test/features/board/domain/usecases/sanitize_phone_number_test.dart` (novo)
- `mobile/test/features/board/presentation/phone_dial_controller_test.dart` (novo)
- `mobile/test/features/board/presentation/board_phone_widget_test.dart` (novo)
- `mobile/test/features/board/data/repositories/seed_board_repository_test.dart`
- `mobile/integration_test/app_smoke_test.dart`
- `docs/talktoyou-mobile-migration-plan.md`
- `mobile/docs/sprint_6_report.md` (novo)

## Funcionalidades implementadas

- Tipo Telefone/Emergência disponível no editor.
- Campo de telefone visível apenas para o tipo emergência.
- `BoardItemDraft` agora carrega `telephone`.
- Repositório persiste telefone apenas em cards de emergência.
- Telefone é limpo quando o item deixa de ser de emergência.
- Sanitização de número (dígitos e `+` inicial) para discagem segura.
- Toque em card de emergência fala e abre o discador (número válido).
- Número vazio/ inválido não abre o discador e avisa o usuário.
- Debounce evita disparo repetido da discagem.
- Gerenciamento agora edita cards de emergência e mostra status do número.
- Card mantém visual diferenciado (borda de erro e ícone de telefone).

## Decisões arquiteturais

### Discador substituível

O ambiente segue bloqueando plugins nativos, então a discagem usa a porta
`DialerService` com `InMemoryDialerService`. A troca por `url_launcher` (`tel:`)
substituirá apenas o `dialerServiceProvider`, sem alterar UI ou domínio. Abrir
o discador com `tel:` não efetua a ligação automaticamente.

### Sanitização em domínio

`SanitizePhoneNumber` concentra a regra de discagem segura: mantém apenas
dígitos e um `+` inicial, retornando `null` para entradas vazias/ inválidas.
Isso garante o critério "número vazio não tenta ligar" de forma testável.

### Discagem no toque, com trava de debounce

`PhoneDialController.dial()` decide entre abrir, avisar número ausente ou
ignorar itens não-telefone. A prancha só tenta discar quando a fala não foi
bloqueada pelo debounce, reduzindo o risco de chamadas acidentais.

## Cobertura da matriz Web → Mobile

| Funcionalidade Web | Cobertura Sprint 6 | Status |
| --- | --- | --- |
| Telefone/Emergência | Card fala e abre discador; visual diferenciado | Coberto por porta substituível |
| Cards ligar mamãe/papai | Editáveis, com telefone configurável e status | Coberto |

## Revisão de segurança

O risco de chamada acidental é mitigado: o discador é aberto com `tel:` (não
liga sozinho), número inválido nunca dispara, e o debounce impede repetição. A
implementação nativa deverá manter esse contrato de "abrir sem ligar".

## Revisão de qualidade

A regra crítica (sanitização e decisão de discagem) está coberta por testes de
domínio e de controller, além de widget/integração para o aviso de número
ausente e o campo de telefone no editor.

## Testes e análise estática

- `dart format lib test integration_test` executado com sucesso.
- `flutter analyze` executado com sucesso: `No issues found`.
- `flutter test` executado com sucesso: 50 testes aprovados.
- `flutter test integration_test -d windows` executado com sucesso: 4 testes de integração aprovados.
- `ReadLints` não encontrou erros nos arquivos alterados.

## Pendências controladas

- Discador nativo (`url_launcher`/`tel:`) depende de plugins no ambiente.
- Permissões e variação entre discadores serão tratadas na implementação nativa.
- Backup do telefone junto do item fica para a Sprint 9.

## Próximos passos

Aguardar autorização para iniciar a Sprint 7 (Alarmes e configurações de voz).
