# Sprint 11 — Relatório Técnico

## Objetivo

Recriar o módulo Aprender em experiência Flutter nativa, preservando a máquina
de estados do PWA e usando os cards existentes da prancha.

## Escopo entregue

- **Domínio**
  - `LearningPhase` com `config`, `playing`, `success`.
  - `LearningChallenge` com pasta, card alvo, sequência correta, tabuleiro e instrução.
  - `BuildLearningChallenge` com:
    - alvo sorteado entre cards filhos da pasta;
    - sequência `[pasta, card]` quando `composeMode` está ativo;
    - sequência `[card]` quando `composeMode` está inativo;
    - até 3 distratores de outras pastas;
    - rótulos resolvidos por idioma via `ResolveItemLabel`.
- **Estado**
  - `LearningController` com persistência do toggle `talktoyou_learning_enabled`.
  - Persistência da pasta escolhida em `selected_learning_folder`.
  - Validação de cliques em ordem exata, erro com reset da sequência e sucesso.
- **UI**
  - Nova rota `/learning`.
  - Tela nativa com ativação, seleção de categoria, iniciar jogo, instrução,
    tabuleiro de opções e feedback.
  - Atalho em Configurações.
- **Áudio**
  - O desafio toca a sequência correta ao iniciar.
  - Cada toque fala o card selecionado.
  - Feedback de erro/sucesso usa o serviço de fala substituível.

## Critérios de aceite

- Fluxo CONFIG → PLAYING → SUCCESS preservado: **concluído**.
- Distratores funcionam: **concluído**.
- Composição funciona: **concluído** (`composeMode` gera pasta + card).
- Testes de estado passam: **concluído** (`learning_controller_test`).

## Arquivos principais

- `mobile/lib/features/learning/domain/entities/learning_phase.dart` (novo)
- `mobile/lib/features/learning/domain/entities/learning_challenge.dart` (novo)
- `mobile/lib/features/learning/domain/usecases/build_learning_challenge.dart` (novo)
- `mobile/lib/features/learning/presentation/providers/learning_providers.dart` (novo)
- `mobile/lib/features/learning/presentation/learning_screen.dart` (novo)
- `mobile/lib/app/app_router.dart`
- `mobile/lib/features/settings/presentation/settings_screen.dart`
- `mobile/test/features/learning/domain/usecases/build_learning_challenge_test.dart` (novo)
- `mobile/test/features/learning/presentation/learning_controller_test.dart` (novo)
- `mobile/test/features/learning/presentation/learning_widget_test.dart` (novo)
- `mobile/integration_test/app_smoke_test.dart`
- `docs/talktoyou-mobile-migration-plan.md`

## Qualidade

- `dart format`: aplicado.
- `flutter analyze`: sem problemas.
- `flutter test`: 96 testes passando.
- `flutter test integration_test -d windows`: 9 testes passando.

## Pontos de atenção

- Textos internos do Aprender ainda usam português em algumas mensagens de feedback.
  A estrutura de i18n já existe e pode receber chaves específicas em uma rodada de
  refinamento.
- A UX precisa ser validada com crianças/baixa visão em dispositivo real, conforme
  risco já previsto no plano.

## Status do plano

Todas as sprints planejadas (1 a 11) foram implementadas no escopo mobile
e documentadas.
