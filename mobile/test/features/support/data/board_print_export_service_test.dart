/**
 * @file board_print_export_service_test.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description testes do serviço de exportação imprimível da prancha
 * @motivation Validar uma página por pasta, tradução e preservação de cards personalizados.
 */

import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_you_mobile/features/board/domain/entities/board_item.dart';
import 'package:talk_to_you_mobile/features/support/data/board_print_export_service.dart';
import 'package:talk_to_you_mobile/shared/domain/value_objects/language_code.dart';

void main() {
  final service = BoardPrintExportService();

  test('gera uma página por pasta com cards filhos diretos', () {
    final document = service.buildDocument(
      const [
        BoardItem(
          id: 1,
          parentId: 0,
          type: BoardItemType.folder,
          label: 'Eu Quero',
          systemKey: 'want',
          isSystem: true,
        ),
        BoardItem(
          id: 2,
          parentId: 1,
          type: BoardItemType.card,
          label: 'Água',
          systemKey: 'water',
          isSystem: true,
        ),
      ],
      language: LanguageCode.enUs,
      generatedAt: DateTime.utc(2026, 7, 3),
    );

    expect(document.pages, hasLength(1));
    expect(document.pages.single.title, 'I Want');
    expect(document.pages.single.cards.single.label, 'Water');
    expect(document.toPlainText(), contains('## I Want'));
    expect(document.toPlainText(), contains('- Water'));
  });

  test('preserva label de card personalizado', () {
    final document = service.buildDocument(const [
      BoardItem(
        id: 1,
        parentId: 0,
        type: BoardItemType.folder,
        label: 'Minha pasta',
      ),
      BoardItem(
        id: 2,
        parentId: 1,
        type: BoardItemType.card,
        label: 'Remédio do João',
      ),
    ], language: LanguageCode.esEs);

    expect(document.pages.single.title, 'Minha pasta');
    expect(document.pages.single.cards.single.label, 'Remédio do João');
  });
}
