# Sprint 1 — Relatório Técnico

## Objetivo

Criar a fundação técnica do TalkToYou Mobile em Flutter, isolada do PWA, com
arquitetura Feature First, Clean Architecture, Material Design 3, navegação,
injeção de dependência, contratos de persistência e testes mínimos.

## Verificações prévias obrigatórias

### Documentação e rastreabilidade

A documentação gerada em `docs/talktoyou-mobile-migration-plan.md` foi revisada
antes da criação do projeto Flutter. Não foram encontradas lacunas impeditivas
entre engenharia reversa, backlog, fluxos e matriz de rastreabilidade para o
escopo da Sprint 1.

### Bloqueador Dexie (revalidado em jul/2026)

Resultado da análise original (Sprint 1):

- A auditoria inicial registrou incorretamente que `js/vendor/dexie.min.js` estava ausente.
- **Revalidação:** o arquivo existe em `js/vendor/dexie.min.js` (~81 KB), está versionado no Git e é referenciado por `index.html` e `sw.js`.
- A dependência é utilizada pelo PWA: `dexie-setup.js` executa `new Dexie(...)`, e múltiplos módulos usam `db.items`.
- **Conclusão:** não é bloqueador do PWA nem do mobile. No mobile, Dexie/IndexedDB foi substituído por SQLite via `sqflite`.

### Bloqueador de plugins Flutter no ambiente

Durante a Sprint 1, a inclusão de `sqflite` e `path_provider` falhou no Windows
com a mensagem de necessidade de Developer Mode para suporte a symlinks.

Decisão:

- Remover os plugins nativos nesta Sprint.
- Manter `LocalDatabase`, `DatabaseMigration`, `TalkToYouSchema` e contratos de
  repositório como base.
- Adicionar implementação concreta de SQLite quando o ambiente estiver apto a
  compilar plugins.

## Arquivos criados ou modificados

- `mobile/` — projeto Flutter isolado.
- `mobile/lib/main.dart`
- `mobile/lib/app/talk_to_you_app.dart`
- `mobile/lib/app/app_router.dart`
- `mobile/lib/app/app_theme.dart`
- `mobile/lib/core/version/talk_to_you_versions.dart`
- `mobile/lib/core/errors/app_failure.dart`
- `mobile/lib/core/database/local_database_contract.dart`
- `mobile/lib/core/database/talk_to_you_schema.dart`
- `mobile/lib/core/storage/preferences_repository.dart`
- `mobile/lib/core/platform/platform_services.dart`
- `mobile/lib/design_system/talk_to_you_spacing.dart`
- `mobile/lib/shared/domain/value_objects/language_code.dart`
- `mobile/lib/features/board/domain/entities/board_item.dart`
- `mobile/lib/features/board/domain/repositories/board_repository.dart`
- `mobile/lib/features/board/domain/usecases/build_speech_sequence.dart`
- `mobile/lib/features/splash/presentation/splash_screen.dart`
- `mobile/test/widget_test.dart`
- `mobile/test/features/board/domain/entities/board_item_test.dart`
- `mobile/test/features/board/domain/usecases/build_speech_sequence_test.dart`
- `mobile/docs/architecture_decisions.md`
- `mobile/docs/sprint_1_report.md`

## Funcionalidades implementadas na Sprint 1

- App Flutter inicial compilável.
- Material Design 3 claro/escuro.
- ProviderScope/Riverpod como base de DI.
- GoRouter com rota inicial.
- Tela inicial provisória da fundação.
- Entidade `BoardItem` compatível com tipos funcionais do PWA.
- Caso de uso `BuildSpeechSequence`, preservando a regra de `composeMode`.
- Contratos para banco, preferências e serviços de plataforma.
- Testes de widget e unidade.

## Cobertura da matriz na Sprint 1

| Item da matriz | Cobertura Sprint 1 | Status |
| --- | --- | --- |
| Splash/inicialização | Tela inicial provisória e app shell | Coberto |
| PWA/offline | Substituição planejada por infraestrutura nativa | Coberto como decisão |
| Versionamento | Constantes app/seed/schema criadas | Coberto |

Nenhuma funcionalidade de Sprints futuras foi implementada.

## Revisão arquitetural

A estrutura criada respeita separação de camadas e permite adicionar features
sem misturar UI, domínio e infraestrutura. Serviços nativos foram isolados por
contratos para evitar acoplamento prematuro.

## Revisão de performance

O app inicial não executa operações pesadas no boot. O tema e o router são
instanciados de forma simples. Não há banco, IO, câmera, áudio ou timers ativos
na Sprint 1.

## Revisão de segurança

Nenhuma permissão sensível foi adicionada. Contratos futuros para TTS, discador,
alarme e microfone estão isolados para permitir revisão por permissão quando as
implementações forem conectadas.

## Revisão de qualidade

O template de contador foi removido. Código novo possui documentação e testes
para regras iniciais.

## Testes e análise estática

- `dart format .` executado com sucesso.
- `flutter analyze` executado com sucesso: `No issues found`.
- `flutter test` executado com sucesso: 5 testes aprovados.
- `flutter test integration_test -d windows` executado com sucesso: 1 teste de integração aprovado.

Testes cobertos:

- Renderização da tela inicial com `ProviderScope`, `GoRouter` e Material 3.
- Serialização/desserialização de `BoardItemType`, incluindo `emergency-phone`.
- Regra de composição de fala com `composeMode`.
- Smoke test de integração abrindo o app com a árvore real de providers.

## Ajustes de análise

O arquivo `analysis_options.yaml` preserva o padrão documental herdado do PWA
(`/** ... */`) desativando apenas os diagnósticos de estilo relacionados a esse
formato. Erros reais, regras do `flutter_lints` e demais verificações continuam
ativos.

## Pendências

- Habilitar Developer Mode/symlinks no Windows para permitir plugins nativos.
- Adicionar implementação concreta de SQLite.
- Criar seed oficial no mobile na Sprint 2.
- Implementar prancha real na Sprint 2.

## Próximos passos

Aguardar autorização para iniciar a Sprint 2.

