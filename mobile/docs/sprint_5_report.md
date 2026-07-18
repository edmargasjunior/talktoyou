# Sprint 5 — Relatório Técnico

## Objetivo

Adicionar suporte funcional a mídia personalizada: imagem do usuário e áudio
gravado, garantindo que áudio personalizado substitua TTS ao tocar o card.

## Sprints restantes

- Sprint 6 — Telefone/Emergência.
- Sprint 7 — Alarmes e configurações de voz.
- Sprint 8 — Internacionalização.
- Sprint 9 — Backup, restauração e limpeza.
- Sprint 10 — Conteúdo auxiliar e PDF.
- Sprint 11 — Módulo Aprender.

## Arquivos criados ou modificados

- `mobile/lib/core/platform/media_services.dart` (novo)
- `mobile/lib/features/board/domain/entities/board_item_draft.dart`
- `mobile/lib/features/board/data/repositories/seed_board_repository.dart`
- `mobile/lib/features/board/presentation/providers/media_providers.dart` (novo)
- `mobile/lib/features/board/presentation/providers/speech_providers.dart`
- `mobile/lib/features/board/presentation/board_item_editor_screen.dart`
- `mobile/lib/features/board/presentation/widgets/board_item_tile.dart`
- `mobile/test/features/board/data/repositories/seed_board_repository_test.dart`
- `mobile/test/features/board/presentation/board_speech_controller_test.dart`
- `mobile/test/features/board/presentation/board_crud_widget_test.dart`
- `mobile/integration_test/app_smoke_test.dart`
- `docs/talktoyou-mobile-migration-plan.md`
- `mobile/docs/sprint_5_report.md` (novo)

## Funcionalidades implementadas

- `BoardItemDraft` agora aceita `image` e `audioPath`.
- Repositório em memória salva e atualiza imagem/áudio personalizados.
- Editor exibe seção "Mídia personalizada".
- Editor permite informar referência de imagem e referência/caminho de áudio.
- Serviço `ImageMediaService` prepara/normaliza referência de imagem antes de salvar.
- Serviço `CustomAudioService` reproduz áudio personalizado por porta substituível.
- Toque em card com `audioPath` reproduz áudio personalizado e não chama TTS.
- Barra de frase continua exibindo o rótulo para feedback visual/acessível.
- Card com imagem personalizada mostra visual específico em vez de emoji.
- Card com áudio personalizado mostra badge de áudio.

## Decisões arquiteturais

### Portas substituíveis de mídia

Foram criadas `ImageMediaService` e `CustomAudioService`. O ambiente Windows
continua bloqueando plugins nativos que dependem de symlinks/Developer Mode,
então a Sprint entrega implementações em memória. Quando câmera, galeria,
microfone e player nativo forem habilitados, os providers serão substituídos
sem mudar domínio, editor ou prancha.

### Áudio personalizado antes do TTS

`BoardSpeechController` mantém a composição de frase, mas antes de chamar TTS
verifica `audioPath`. Quando há áudio, usa `CustomAudioService.play()` e não
aciona `SpeechService.speak()`. Isso preserva a regra do PWA: áudio do usuário
tem prioridade sobre síntese de voz.

### Imagem otimizada como contrato

`ImageMediaService.optimizeImageReference()` hoje normaliza entrada textual
(`trim` e vazio como `null`). A implementação nativa futura fará cópia para
storage local, resize e compressão. O contrato já fixa onde essa regra vive.

## Cobertura da matriz Web → Mobile

| Funcionalidade Web | Cobertura Sprint 5 | Status |
| --- | --- | --- |
| Áudio gravado | `audioPath` substitui TTS ao tocar card | Coberto por porta substituível |
| Gravação de microfone | Contrato/fluxo de áudio pronto | Parcial controlado; plugin nativo pendente |
| Imagem personalizada | Editor salva referência e tile exibe visual customizado | Parcial controlado; câmera/galeria nativas pendentes |

## Revisão de segurança

Nenhuma permissão sensível foi solicitada nesta Sprint porque plugins nativos
seguem bloqueados. O risco de permissões Android/iOS fica isolado para a futura
implementação concreta dos serviços de mídia.

## Revisão de performance

A imagem ainda é uma referência leve. A otimização real (resize/compressão)
ficará concentrada em `ImageMediaService`, evitando que arquivos grandes
cheguem diretamente ao repositório quando a implementação nativa for conectada.

## Revisão de qualidade

As regras críticas foram testadas no repositório e no controller de fala:
persistência de `image`/`audioPath`, trim de valores, e prioridade de áudio
customizado sobre TTS.

## Testes e análise estática

- `dart format lib test integration_test` executado com sucesso.
- `flutter analyze` executado com sucesso: `No issues found`.
- `flutter test` executado com sucesso: 37 testes aprovados.
- `flutter test integration_test -d windows` executado com sucesso: 3 testes de integração aprovados.
- `ReadLints` não encontrou erros nos arquivos alterados.

## Pendências controladas

- Captura real de câmera/galeria depende de plugins nativos.
- Gravação real de microfone depende de plugins nativos.
- Reprodução real de arquivo de áudio depende de plugin/player nativo.
- Backup de mídia em base64 fica para a Sprint 9.

## Próximos passos

Aguardar autorização para iniciar a Sprint 6 (Telefone/Emergência).
