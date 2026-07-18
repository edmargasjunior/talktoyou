# Sprint 8 — Relatório Técnico

## Objetivo

Suportar pt-BR, en-US e es-ES com personalização por idioma, traduzindo a UI e
os cards oficiais sem alterar automaticamente cards personalizados do usuário.

## Escopo entregue

- **Infraestrutura i18n**
  - `AppStrings` + `AppStringsCatalog` com traduções das telas mobile.
  - `OfficialCardTranslations` alinhado ao `SYSTEM_CARDS` do PWA (seed atual).
  - `ResolveItemLabel` unifica exibição e fala: `customLabels` → tradução
    oficial (`systemKey`) → `label` base.
  - Providers `appStringsProvider`, `currentLanguageProvider`,
    `resolveItemLabelProvider`.
  - `flutter_localizations` + delegates no `MaterialApp`.
- **Persistência de idioma**
  - `AppSettings.language` com chave `talktoyou_language` (compatível com PWA).
  - Seletor de idioma na tela de configurações.
- **UI traduzida**
  - Prancha, gerenciamento, editor e configurações usam `AppStrings`.
  - `BoardItemTile` recebe `displayLabel` resolvido por idioma.
- **Editor**
  - Campos opcionais de personalização por idioma (pt-BR, en-US, es-ES).
  - Persistência via `BoardItemDraft.customLabels`.

## Check-in de qualidade (Sprint 8)

| Critério de aceite | Status | Evidência |
|---|---|---|
| Troca de idioma atualiza UI | ✅ | `board_i18n_widget_test`, integração `troca idioma para inglês` |
| Troca de idioma atualiza cards oficiais | ✅ | `EMERGÊNCIA` → `EMERGENCY`, `Início` → `Home` |
| Cards personalizados não são traduzidos automaticamente | ✅ | `resolve_item_label_test` (`Meu lanche` em en-US/es-ES) |
| `customLabels` prevalecem sobre tradução oficial | ✅ | `resolve_item_label_test`, `resolve_spoken_label_test` (herdado) |
| Idioma persistido (`talktoyou_language`) | ✅ | `settings_controller_test` |
| Paridade fala = exibição | ✅ | `ResolveSpokenLabel` delega a `ResolveItemLabel` |
| Compatibilidade Material (delegates) | ✅ | `flutter_localizations` configurado |
| Análise estática limpa | ✅ | `flutter analyze` sem issues |
| Testes automatizados | ✅ | 73 unit/widget + 6 integração |

### Pontos de atenção (não bloqueantes)

- Dicionário oficial cobre o **seed da Sprint 2**, não o catálogo completo do PWA
  (~200 chaves). Chaves desconhecidas caem no `label` base (comportamento seguro).
- Mensagens de `AppFailure` no repositório permanecem em português (camada de erro
  ainda não internacionalizada — aceitável nesta sprint).
- `MaterialApp` não usa `gen-l10n`; strings ficam em catálogo Dart próprio, alinhado
  ao estilo feature-first do projeto.

### Veredito do check-in

**Sprint 8 bem implementada** para o escopo e critérios de aceite definidos no plano
de migração. A arquitetura preserva extensibilidade (novas strings/chaves) e mantém
regra de negócio idêntica ao PWA para prioridade de rótulos.

## Sprints restantes

- Sprint 9 — Backup, restauração e limpeza.
- Sprint 10 — Conteúdo auxiliar e PDF.
- Sprint 11 — Módulo Aprender.

## Arquivos principais

- `mobile/lib/features/i18n/data/official_card_translations.dart` (novo)
- `mobile/lib/features/i18n/data/app_strings_catalog.dart` (novo)
- `mobile/lib/features/i18n/domain/entities/app_strings.dart` (novo)
- `mobile/lib/features/i18n/presentation/providers/i18n_providers.dart` (novo)
- `mobile/lib/features/board/domain/usecases/resolve_item_label.dart` (novo)
- `mobile/lib/features/board/domain/usecases/resolve_spoken_label.dart`
- `mobile/lib/features/settings/domain/entities/app_settings.dart`
- `mobile/lib/features/settings/presentation/settings_screen.dart`
- `mobile/lib/features/board/presentation/board_screen.dart`
- `mobile/lib/features/board/presentation/board_item_editor_screen.dart`
- `mobile/lib/features/board/presentation/manage_board_screen.dart`
- `mobile/lib/features/board/presentation/widgets/board_item_tile.dart`
- `mobile/lib/app/talk_to_you_app.dart`
- `mobile/pubspec.yaml` (`flutter_localizations`)
- Testes novos/atualizados em `mobile/test/` e `mobile/integration_test/`
- `docs/talktoyou-mobile-migration-plan.md`

## Qualidade

- `dart format`: aplicado.
- `flutter analyze`: sem problemas.
- `flutter test`: 73 testes passando.
- `flutter test integration_test -d windows`: 6 testes passando.
