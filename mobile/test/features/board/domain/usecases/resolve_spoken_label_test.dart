/**
 * @file resolve_spoken_label_test.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description testes unitários da resolução de rótulo falado
 * @motivation Garantir prioridade de personalização por idioma e fallback para o rótulo base.
 */

import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_you_mobile/features/board/domain/entities/board_item.dart';
import 'package:talk_to_you_mobile/features/board/domain/usecases/resolve_spoken_label.dart';
import 'package:talk_to_you_mobile/shared/domain/value_objects/language_code.dart';

void main() {
  final usecase = ResolveSpokenLabel();

  test('usa o rótulo base quando não há personalização', () {
    const item = BoardItem(
      id: 1,
      parentId: 0,
      type: BoardItemType.card,
      label: '  Água  ',
    );

    expect(usecase(item), 'Água');
  });

  test('prioriza personalização do idioma solicitado', () {
    const item = BoardItem(
      id: 1,
      parentId: 0,
      type: BoardItemType.card,
      label: 'Água',
      customLabels: {'en-US': 'Water'},
    );

    expect(usecase(item, language: LanguageCode.enUs), 'Water');
  });

  test('ignora personalização vazia e cai no rótulo base', () {
    const item = BoardItem(
      id: 1,
      parentId: 0,
      type: BoardItemType.card,
      label: 'Água',
      customLabels: {'pt-BR': '   '},
    );

    expect(usecase(item), 'Água');
  });
}
