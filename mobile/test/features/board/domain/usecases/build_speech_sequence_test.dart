/**
 * @file build_speech_sequence_test.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description testes unitários da regra de composição de fala
 * @motivation Garantir que a regra `composeMode` identificada no PWA esteja preservada no domínio mobile.
 */

import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_you_mobile/features/board/domain/entities/board_item.dart';
import 'package:talk_to_you_mobile/features/board/domain/usecases/build_speech_sequence.dart';

void main() {
  final usecase = BuildSpeechSequence();

  const parent = BoardItem(
    id: 1,
    parentId: 0,
    type: BoardItemType.folder,
    label: 'Eu quero',
    composeMode: true,
  );

  const child = BoardItem(
    id: 2,
    parentId: 1,
    type: BoardItemType.card,
    label: 'Água',
  );

  test('inclui pasta quando composeMode está ativo', () {
    final sequence = usecase(parent: parent, item: child);

    expect(sequence, [parent, child]);
  });

  test('fala apenas o card quando não há pasta pai', () {
    final sequence = usecase(item: child);

    expect(sequence, [child]);
  });
}
