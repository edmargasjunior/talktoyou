/**
 * @file resolve_item_label_test.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description testes da resolução de rótulos exibidos/falados
 * @motivation Garantir prioridade customLabels > tradução oficial > label base.
 */

import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_you_mobile/features/board/domain/entities/board_item.dart';
import 'package:talk_to_you_mobile/features/board/domain/usecases/resolve_item_label.dart';
import 'package:talk_to_you_mobile/shared/domain/value_objects/language_code.dart';

void main() {
  final usecase = ResolveItemLabel();

  const officialWater = BoardItem(
    id: 1,
    parentId: 0,
    type: BoardItemType.card,
    label: 'Água',
    systemKey: 'water',
    isSystem: true,
  );

  const userCard = BoardItem(
    id: 2,
    parentId: 0,
    type: BoardItemType.card,
    label: 'Meu lanche',
    isSystem: false,
  );

  test('traduz card oficial pelo systemKey', () {
    expect(usecase(officialWater, language: LanguageCode.enUs), 'Water');
    expect(usecase(officialWater, language: LanguageCode.esEs), 'Agua');
  });

  test('prioriza customLabels sobre tradução oficial', () {
    const customized = BoardItem(
      id: 3,
      parentId: 0,
      type: BoardItemType.card,
      label: 'Água',
      systemKey: 'water',
      isSystem: true,
      customLabels: {'en-US': 'Cold water'},
    );

    expect(usecase(customized, language: LanguageCode.enUs), 'Cold water');
  });

  test('não traduz automaticamente cards personalizados do usuário', () {
    expect(usecase(userCard, language: LanguageCode.enUs), 'Meu lanche');
    expect(usecase(userCard, language: LanguageCode.esEs), 'Meu lanche');
  });

  test('usa label base quando card oficial não tem tradução conhecida', () {
    const unknown = BoardItem(
      id: 4,
      parentId: 0,
      type: BoardItemType.card,
      label: 'Card novo',
      systemKey: 'unknown_key',
      isSystem: true,
    );

    expect(usecase(unknown, language: LanguageCode.enUs), 'Card novo');
  });
}
