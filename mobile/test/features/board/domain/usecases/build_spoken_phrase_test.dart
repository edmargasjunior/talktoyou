/**
 * @file build_spoken_phrase_test.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description testes unitários da montagem da frase falada
 * @motivation Validar composição pasta+card e normalização de espaços da frase final.
 */

import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_you_mobile/features/board/domain/entities/board_item.dart';
import 'package:talk_to_you_mobile/features/board/domain/usecases/build_spoken_phrase.dart';

void main() {
  final usecase = BuildSpokenPhrase();

  const want = BoardItem(
    id: 1,
    parentId: 0,
    type: BoardItemType.folder,
    label: 'Eu Quero',
    composeMode: true,
  );

  const water = BoardItem(
    id: 2,
    parentId: 1,
    type: BoardItemType.card,
    label: 'Água',
  );

  test('junta pasta e card em uma frase composta', () {
    expect(usecase(const [want, water]), 'Eu Quero Água');
  });

  test('fala apenas o card quando a sequência tem um item', () {
    expect(usecase(const [water]), 'Água');
  });

  test('normaliza espaços e ignora rótulos vazios', () {
    const spaced = BoardItem(
      id: 3,
      parentId: 0,
      type: BoardItemType.card,
      label: '  ',
    );

    expect(usecase(const [want, spaced, water]), 'Eu Quero Água');
  });
}
