/**
 * @file board_item_test.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description testes unitários da entidade BoardItem
 * @motivation Proteger a compatibilidade de tipos entre backup web e domínio mobile.
 */

import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_you_mobile/features/board/domain/entities/board_item.dart';

void main() {
  group('BoardItemType', () {
    test('serializa emergency-phone com o mesmo valor do PWA', () {
      expect(BoardItemType.emergencyPhone.serializedName, 'emergency-phone');
    });

    test('desserializa tipos compatíveis com o PWA', () {
      expect(BoardItemType.fromSerializedName('folder'), BoardItemType.folder);
      expect(BoardItemType.fromSerializedName('card'), BoardItemType.card);
      expect(
        BoardItemType.fromSerializedName('emergency-phone'),
        BoardItemType.emergencyPhone,
      );
    });
  });
}
