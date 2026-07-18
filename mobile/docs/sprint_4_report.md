# Sprint 4 — Relatório Técnico

## Objetivo

Permitir personalização estrutural da prancha: criar, editar, gerenciar e
excluir cards/pastas, validando nome obrigatório, seleção de pai e bloqueio de
ciclos.

## Sprints restantes

- Sprint 5 — Mídia personalizada.
- Sprint 6 — Telefone/Emergência.
- Sprint 7 — Alarmes e configurações de voz.
- Sprint 8 — Internacionalização.
- Sprint 9 — Backup, restauração e limpeza.
- Sprint 10 — Conteúdo auxiliar e PDF.
- Sprint 11 — Módulo Aprender.

## Arquivos criados ou modificados

- `mobile/lib/features/board/domain/entities/board_item.dart`
- `mobile/lib/features/board/domain/entities/board_item_draft.dart` (novo)
- `mobile/lib/features/board/domain/repositories/board_repository.dart`
- `mobile/lib/features/board/data/repositories/seed_board_repository.dart`
- `mobile/lib/features/board/presentation/providers/board_providers.dart`
- `mobile/lib/features/board/presentation/manage_board_screen.dart` (novo)
- `mobile/lib/features/board/presentation/board_item_editor_screen.dart` (novo)
- `mobile/lib/features/board/presentation/board_screen.dart`
- `mobile/lib/app/app_router.dart`
- `mobile/test/features/board/data/repositories/seed_board_repository_test.dart`
- `mobile/test/features/board/presentation/board_crud_widget_test.dart` (novo)
- `mobile/integration_test/app_smoke_test.dart`
- `docs/talktoyou-mobile-migration-plan.md`
- `mobile/docs/sprint_4_report.md` (novo)

## Funcionalidades implementadas

- Criação de cards e pastas.
- Edição estrutural de cards e pastas.
- Nome obrigatório validado no formulário e no repositório.
- Seleção de pasta pai, incluindo raiz.
- `composeMode` disponível apenas para pastas.
- Bloqueio de ciclos ao mover pasta para ela mesma ou descendente.
- Exclusão recursiva de item e descendentes.
- Tela de gerenciamento com listagem completa.
- Rotas de gerenciamento, criação e edição.
- Refresh automático da prancha/listagem após mutações via revisão Riverpod.

## Decisões arquiteturais

### `BoardItemDraft`

Foi criado `BoardItemDraft` para representar entrada de formulário separada do
item persistido. Isso evita que a UI invente IDs e preserva o contrato futuro
com SQLite.

### Repositório em memória mutável

`SeedBoardRepository` foi evoluído para aceitar mutações em memória. A decisão
mantém o progresso da Sprint apesar do bloqueio ambiental de plugins nativos.
A implementação persistente futura substituirá apenas o provider, mantendo
`BoardRepository`.

### Refresh por revisão

`boardRevisionProvider` incrementa após cada mutação. `boardChildrenProvider` e
`boardItemsProvider` observam essa revisão e recarregam dados sem acoplar telas
ao detalhe de persistência.

### Telefone/Emergência fora do editor estrutural

Itens `emergency-phone` continuam visíveis e removíveis no gerenciamento, mas
sua edição específica fica para a Sprint 6, quando o formulário incluirá
telefone/discador.

## Cobertura da matriz Web → Mobile

| Funcionalidade Web | Cobertura Sprint 4 | Status |
| --- | --- | --- |
| CRUD de card | Criação/edição com nome e pai obrigatórios | Coberto |
| CRUD de pasta | Criação/edição com `composeMode` | Coberto |
| Detecção de ciclo | Repositório e UI bloqueiam pais inválidos/descendentes | Coberto |
| Gerenciamento de itens | Tela lista todos os itens e abre editor | Coberto |
| Excluir item | Exclusão recursiva remove descendentes | Coberto |

## Revisão de segurança

O risco principal é perda de dados por exclusão. A UI exige confirmação antes
de excluir e a regra é recursiva de forma explícita. Persistência real e
rollback continuam planejados para Sprint 9.

## Revisão de qualidade

Validações críticas foram duplicadas de forma intencional: feedback imediato
no formulário e invariantes no repositório. Assim, testes de domínio continuam
protegendo o comportamento mesmo quando a UI mudar.

## Testes e análise estática

- `dart format lib test integration_test` executado com sucesso.
- `flutter analyze` executado com sucesso: `No issues found`.
- `flutter test` executado com sucesso: 33 testes aprovados.
- `flutter test integration_test -d windows` executado com sucesso: 3 testes de integração aprovados.
- `ReadLints` não encontrou erros nos arquivos alterados.

## Pendências controladas

- Persistência real SQLite ainda depende do ambiente com symlink/Developer Mode.
- CRUD de `emergency-phone` com telefone fica para a Sprint 6.
- Imagem/áudio personalizados ficam para a Sprint 5.
- Backup/rollback de alterações fica para a Sprint 9.

## Próximos passos

Aguardar autorização para iniciar a Sprint 5 (Mídia personalizada).
