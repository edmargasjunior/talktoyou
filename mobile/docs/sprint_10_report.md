# Sprint 10 — Relatório Técnico

## Objetivo

Entregar recursos de suporte ao cuidador: ajuda/manual, privacidade, apoio/PIX
e exportação imprimível da prancha, respeitando idioma atual e mantendo portas
substituíveis para PDF/impressão nativos no futuro.

## Escopo entregue

- **Ajuda/manual por idioma**
  - Conteúdo em pt-BR, en-US e es-ES.
  - Tela nativa substitui as páginas `ajuda*.html` do PWA.
- **Privacidade por idioma**
  - Explica arquitetura local-first, permissões futuras e responsabilidade sobre backups.
  - Conteúdo em pt-BR, en-US e es-ES.
- **Apoio/PIX**
  - Tela nativa de apoio ao projeto.
  - Cópia da chave PIX herdada do PWA com feedback por snackbar.
- **Exportação imprimível / alternativa mobile ao PDF**
  - `BoardPrintExportService` gera documento com uma página por pasta.
  - Rótulos usam `ResolveItemLabel`, então respeitam idioma, traduções oficiais e `customLabels`.
  - Saída textual copiável serve como alternativa mobile ao PDF enquanto plugins de arquivo/impressão não estão conectados.

## Decisão sobre PDF

O critério aceitava “PDF funcional ou alternativa mobile aprovada”. Como o ambiente
ainda evita dependência de plugins nativos, a Sprint 10 entrega uma alternativa
mobile testável e substituível:

- estrutura equivalente ao PDF do PWA (uma página por pasta);
- prévia textual copiável;
- serviço puro (`BoardPrintExportService`) isolado da UI;
- pronto para futura troca por plugin de PDF/impressão sem alterar domínio.

## Rotas e navegação

- `/help` — Ajuda / Manual.
- `/privacy` — Privacidade.
- `/donation` — Apoiar o projeto / PIX.
- `/print-export` — Exportar prancha.
- Entradas adicionadas em `Configurações`.

## Sprints restantes

- Sprint 11 — Módulo Aprender.

## Arquivos principais

- `mobile/lib/features/support/data/support_content_catalog.dart` (novo)
- `mobile/lib/features/support/data/board_print_export_service.dart` (novo)
- `mobile/lib/features/support/presentation/support_content_screen.dart` (novo)
- `mobile/lib/features/support/presentation/board_print_export_screen.dart` (novo)
- `mobile/lib/features/support/presentation/providers/support_providers.dart` (novo)
- `mobile/lib/app/app_router.dart`
- `mobile/lib/features/settings/presentation/settings_screen.dart`
- `mobile/test/features/support/data/board_print_export_service_test.dart` (novo)
- `mobile/test/features/support/presentation/support_widget_test.dart` (novo)
- `mobile/integration_test/app_smoke_test.dart`
- `docs/talktoyou-mobile-migration-plan.md`

## Qualidade

- `dart format`: aplicado.
- `flutter analyze`: sem problemas.
- `flutter test`: 89 testes passando.
- `flutter test integration_test -d windows`: 8 testes passando.

## Pendências para ambiente com plugins

- Conectar geração real de PDF e diálogo de impressão/salvamento nativo.
- Evoluir prévia textual para layout visual fiel ao PDF web (grade com cartões).
