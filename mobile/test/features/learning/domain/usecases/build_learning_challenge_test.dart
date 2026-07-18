/**
 * @file build_learning_challenge_test.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description testes do caso de uso de desafio do Aprender
 * @motivation Validar composição, alvo e distratores do módulo Aprender.
 */

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_you_mobile/features/board/domain/entities/board_item.dart';
import 'package:talk_to_you_mobile/features/learning/domain/usecases/build_learning_challenge.dart';
import 'package:talk_to_you_mobile/shared/domain/value_objects/language_code.dart';

void main() {
  const parent = BoardItem(
    id: 1,
    parentId: 0,
    type: BoardItemType.folder,
    label: 'Eu Quero',
    systemKey: 'want',
    isSystem: true,
    composeMode: true,
  );
  const water = BoardItem(
    id: 2,
    parentId: 1,
    type: BoardItemType.card,
    label: 'Água',
    systemKey: 'water',
    isSystem: true,
  );
  const yes = BoardItem(
    id: 3,
    parentId: 9,
    type: BoardItemType.card,
    label: 'Sim',
    systemKey: 'yes',
    isSystem: true,
  );

  test('monta sequência com pasta quando composeMode está ativo', () {
    final challenge = BuildLearningChallenge(random: Random(1))(
      parentFolder: parent,
      childCards: const [water],
      allItems: const [parent, water, yes],
      language: LanguageCode.enUs,
    );

    expect(challenge.usesCompose, isTrue);
    expect(challenge.correctSequenceIds, [1, 2]);
    expect(challenge.instruction, 'Monte a frase: I Want + Water');
    expect(challenge.boardCards.map((item) => item.id), containsAll([1, 2, 3]));
  });

  test('monta sequência simples quando composeMode está desligado', () {
    const simpleParent = BoardItem(
      id: 10,
      parentId: 0,
      type: BoardItemType.folder,
      label: 'Comunicação',
      composeMode: false,
    );
    final challenge = BuildLearningChallenge(random: Random(1))(
      parentFolder: simpleParent,
      childCards: const [yes],
      allItems: const [simpleParent, yes, water],
      language: LanguageCode.ptBr,
    );

    expect(challenge.usesCompose, isFalse);
    expect(challenge.correctSequenceIds, [3]);
    expect(challenge.boardCards.map((item) => item.id), isNot(contains(10)));
  });

  test('falha quando pasta não tem cards', () {
    expect(
      () => BuildLearningChallenge()(
        parentFolder: parent,
        childCards: const [],
        allItems: const [parent],
        language: LanguageCode.ptBr,
      ),
      throwsStateError,
    );
  });
}
