# Sprint 3 — Relatório Técnico

## Objetivo

Habilitar comunicação por voz e acessibilidade na prancha: tocar um card
fala o rótulo, pastas com `composeMode` compõem a frase, e preferências de
grade e de proteção contra toques repetidos (debounce) persistem.

## Sprints restantes

- Sprint 4 — CRUD estrutural.
- Sprint 5 — Mídia personalizada.
- Sprint 6 — Telefone/Emergência.
- Sprint 7 — Alarmes e configurações de voz.
- Sprint 8 — Internacionalização.
- Sprint 9 — Backup, restauração e limpeza.
- Sprint 10 — Conteúdo auxiliar e PDF.
- Sprint 11 — Módulo Aprender.

## Arquivos criados ou modificados

- `mobile/lib/features/board/domain/usecases/resolve_spoken_label.dart` (novo)
- `mobile/lib/features/board/domain/usecases/build_spoken_phrase.dart` (novo)
- `mobile/lib/core/platform/in_memory_speech_service.dart` (novo)
- `mobile/lib/core/utils/clock.dart` (novo)
- `mobile/lib/features/board/presentation/providers/speech_providers.dart` (novo)
- `mobile/lib/features/settings/domain/entities/board_grid_size.dart` (novo)
- `mobile/lib/features/settings/domain/entities/app_settings.dart` (novo)
- `mobile/lib/core/storage/in_memory_preferences_repository.dart` (novo)
- `mobile/lib/features/settings/presentation/providers/settings_providers.dart` (novo)
- `mobile/lib/features/settings/presentation/settings_screen.dart` (novo)
- `mobile/lib/features/board/presentation/board_screen.dart` (modificado)
- `mobile/lib/app/app_router.dart` (modificado)
- `mobile/test/features/board/domain/usecases/resolve_spoken_label_test.dart` (novo)
- `mobile/test/features/board/domain/usecases/build_spoken_phrase_test.dart` (novo)
- `mobile/test/features/board/presentation/board_speech_controller_test.dart` (novo)
- `mobile/test/features/settings/presentation/settings_controller_test.dart` (novo)
- `mobile/test/features/board/presentation/board_communication_widget_test.dart` (novo)
- `mobile/integration_test/app_smoke_test.dart` (modificado)
- `docs/talktoyou-mobile-migration-plan.md` (matriz de rastreabilidade atualizada)
- `mobile/docs/sprint_3_report.md` (novo)

## Funcionalidades implementadas

- Card comum fala o rótulo ao ser tocado.
- Pasta com `composeMode` compõe frase (pasta + card).
- Barra de frase visível, em região viva (`liveRegion`) para leitores de tela.
- Indicador visual de fala em andamento.
- Debounce anti-toque opcional (janela de 1200 ms, herdada do PWA).
- Tela de configurações com tamanho de grade (auto / 2 / 3 / 4 / 5 colunas).
- Ajuste dinâmico do grid conforme a preferência escolhida.
- Persistência de grade e debounce via porta de preferências.
- Rótulo falado respeita personalização por idioma (`customLabels`).

## Decisões arquiteturais

### Serviço de fala substituível

O ambiente ainda bloqueia plugins nativos (symlink/Developer Mode), então o
TTS é modelado pela porta `SpeechService` e implementado por
`InMemorySpeechService`, que registra a última fala. Isso permite entregar o
fluxo completo de comunicação (composição, feedback visual, testes) sem
depender de `flutter_tts`. A troca pelo TTS nativo substituirá apenas o
`speechServiceProvider`, sem alterar UI ou domínio.

### Composição de frase em domínio puro

`BuildSpeechSequence` (Sprint 1) monta a sequência semântica; a Sprint 3 soma
`ResolveSpokenLabel` (rótulo falado com prioridade para `customLabels`) e
`BuildSpokenPhrase` (junção e normalização de espaços). A regra de negócio
fica testável e independente de Flutter.

### Debounce determinístico

O debounce vive no `BoardSpeechController` e usa um `clockProvider` injetável,
tornando a janela de 1200 ms testável sem esperas reais. A proteção só age
quando habilitada nas configurações, preservando o comportamento opcional do
PWA para usuários com dificuldade motora.

### Preferências desacopladas do armazenamento

O `SettingsController` (AsyncNotifier) lê e grava por `PreferencesRepository`,
substituindo o `localStorage` do PWA. A implementação atual é
`InMemoryPreferencesRepository`; `shared_preferences` entrará quando os plugins
forem desbloqueados, sem mudar controller nem UI. As chaves seguem as do PWA
(`talktoyou_grid_pref`, `talktoyou_debounce`) para continuidade.

## Cobertura da matriz Web → Mobile

| Funcionalidade Web | Cobertura Sprint 3 | Status |
| --- | --- | --- |
| Cards comuns | Toque fala o rótulo do card | Coberto (áudio gravado na Sprint 5) |
| Composição de frases | Pasta com `composeMode` compõe pasta + card | Coberto |
| TTS | Porta de fala acionada com idioma; barra de frase | Coberto por porta substituível |
| Tamanho de cards | Grade auto/2/3/4/5 aplicada e persistida | Coberto |
| Debounce | Janela de 1200 ms opcional bloqueia toques repetidos | Coberto |
| Labels customizados por idioma | Rótulo falado prioriza `customLabels` | Base pronta (UI de edição na Sprint 8) |

## Revisão arquitetural

A Sprint 3 preserva Clean Architecture e Feature First:

- `domain`: casos de uso de fala (rótulo, frase, sequência).
- `data`/`core`: serviço de fala e repositório de preferências substituíveis.
- `presentation`: controllers Riverpod, tela de configurações e barra de frase.

Nenhuma regra de fala, debounce ou preferência foi colocada em `main.dart`.

## Revisão de acessibilidade

- Barra de frase é `liveRegion`, anunciando a frase composta.
- Opções de grade permitem cards maiores para baixa visão.
- Debounce protege usuários com toque involuntário repetido.
- Cards e opções expõem `Semantics` com rótulo e estado.

## Revisão de performance

O grid segue com `GridView.builder`. A fala é assíncrona e não bloqueia a UI.
A leitura de preferências ocorre uma vez via `AsyncNotifier` e é mantida em
estado, sem IO por toque.

## Revisão de segurança

Nenhuma permissão sensível foi adicionada nesta Sprint. A discagem de cards
`emergency-phone` continua fora de escopo (Sprint 6); o toque neles apenas
compõe/fala como card comum por ora.

## Testes e análise estática

- `dart format lib test` executado com sucesso.
- `flutter analyze` executado com sucesso: `No issues found`.
- `flutter test` executado com sucesso: 26 testes aprovados.
- `flutter test integration_test -d windows` executado com sucesso: 2 testes de integração aprovados.

## Pendências controladas

- TTS nativo (`flutter_tts`) aguarda desbloqueio de plugins no ambiente.
- Persistência nativa de preferências (`shared_preferences`) aguarda o mesmo desbloqueio.
- Configuração de voz específica (voz/idioma do sistema) fica para a Sprint 7.
- Áudio gravado com prioridade sobre TTS fica para a Sprint 5.

## Próximos passos

Aguardar autorização para iniciar a Sprint 4 (CRUD estrutural).
