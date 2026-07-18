# Sprint 2 — Relatório Técnico

## Objetivo

Carregar pré-carga oficial inicial e exibir uma prancha navegável no app
Flutter, preservando a arquitetura criada na Sprint 1 e sem alterar o projeto
web.

## Sprints restantes

- Sprint 3 — Comunicação por voz e acessibilidade.
- Sprint 4 — CRUD estrutural.
- Sprint 5 — Mídia personalizada.
- Sprint 6 — Telefone/Emergência.
- Sprint 7 — Alarmes e configurações de voz.
- Sprint 8 — Internacionalização.
- Sprint 9 — Backup, restauração e limpeza.
- Sprint 10 — Conteúdo auxiliar e PDF.
- Sprint 11 — Módulo Aprender.

## Arquivos criados ou modificados

- `mobile/lib/app/app_router.dart`
- `mobile/lib/features/board/domain/entities/board_item.dart`
- `mobile/lib/features/board/data/datasources/official_seed_data_source.dart`
- `mobile/lib/features/board/data/repositories/seed_board_repository.dart`
- `mobile/lib/features/board/presentation/providers/board_providers.dart`
- `mobile/lib/features/board/presentation/board_screen.dart`
- `mobile/lib/features/board/presentation/widgets/board_item_tile.dart`
- `mobile/test/widget_test.dart`
- `mobile/integration_test/app_smoke_test.dart`
- `mobile/test/features/board/data/datasources/official_seed_data_source_test.dart`
- `mobile/test/features/board/data/repositories/seed_board_repository_test.dart`
- `mobile/docs/sprint_2_report.md`

## Funcionalidades implementadas

- Rota inicial agora abre a prancha.
- Grid responsivo de itens da prancha.
- Renderização visual de pastas, cards e `emergency-phone`.
- Placeholder por emoji oficial.
- Badge visual para pasta e telefone.
- Navegação básica: entrar em pasta e voltar.
- Fonte de seed oficial inicial com as 10 pastas raiz do PWA.
- Cards navegáveis representativos por pasta.
- Cards oficiais `Ligar mamãe` e `Ligar papai` como `emergency-phone`.
- Repositório em memória substituível por SQLite no futuro.

## Decisões arquiteturais

### Seed em memória substituível

Como o ambiente ainda bloqueia plugins nativos que exigem symlinks, a Sprint 2
usa `SeedBoardRepository`, uma implementação em memória de `BoardRepository`.

Isso mantém a UI e o domínio independentes da tecnologia de persistência. A
implementação SQLite futura substituirá apenas o provider do repositório.

### Escopo do seed

A Sprint 2 materializa as 10 pastas raiz oficiais e um conjunto inicial
navegável de cards filhos, incluindo emergência e telefone. A sincronização
persistente completa do seed será feita junto da implementação real de banco
local.

## Cobertura da matriz Web → Mobile

| Funcionalidade Web | Cobertura Sprint 2 | Status |
| --- | --- | --- |
| Prancha raiz | Grid mostra pastas oficiais com `parentId = 0` | Coberto |
| Navegação por pastas | Toque em pasta entra nos filhos e botão voltar retorna | Coberto |
| Botão voltar interno | AppBar exibe voltar quando há caminho | Coberto |
| Placeholder oficial | Emoji oficial renderizado como placeholder inicial | Coberto |
| Seed oficial | Seed inicial com 10 pastas oficiais e cards navegáveis | Parcial controlado |
| Cards ligar mamãe/papai | Incluídos como `emergency-phone` no seed de emergência | Coberto no seed |

## Revisão arquitetural

A Sprint 2 preserva Clean Architecture:

- `data`: fonte de seed e repositório em memória.
- `domain`: entidade e contrato de repositório.
- `presentation`: providers, tela e widgets.

Nenhuma regra de navegação ou seed foi colocada em `main.dart`.

## Revisão de performance

O grid usa `GridView.builder`, evitando construir widgets fora da área visível.
O seed em memória é pequeno nesta Sprint e não executa IO no boot. A ordenação
por ID é simples e local ao repositório.

## Revisão de segurança

Nenhuma permissão sensível foi adicionada. Os cards `emergency-phone` são apenas
representados visualmente e no seed; discagem real fica para a Sprint 6.

## Revisão de qualidade

O código mantém contratos substituíveis e testes cobrindo seed, repositório,
tipos e navegação widget/integration.

## Testes e análise estática

- `dart format .` executado com sucesso.
- `flutter analyze` executado com sucesso: `No issues found`.
- `flutter test` executado com sucesso: 10 testes aprovados.
- `flutter test integration_test -d windows` executado com sucesso: 1 teste de integração aprovado.

## Pendências

- Persistência real SQLite ainda depende do ambiente com symlink/Developer Mode.
- Seed completo persistente será consolidado quando o banco real estiver ativo.
- Fala/TTS e ações de cards ficam para a Sprint 3.
- CRUD e customizações ficam para Sprints posteriores.

## Próximos passos

Aguardar autorização para iniciar a Sprint 3.

