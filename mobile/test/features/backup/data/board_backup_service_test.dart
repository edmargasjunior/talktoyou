/**
 * @file board_backup_service_test.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description testes do serviço de backup JSON v3
 * @motivation Validar compatibilidade do envelope TalkToYou v3 e importação segura.
 */

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_you_mobile/core/errors/app_failure.dart';
import 'package:talk_to_you_mobile/features/backup/data/board_backup_service.dart';
import 'package:talk_to_you_mobile/features/board/domain/entities/board_item.dart';
import 'package:talk_to_you_mobile/shared/domain/value_objects/language_code.dart';

void main() {
  final service = BoardBackupService();

  const items = [
    BoardItem(
      id: 1,
      parentId: 0,
      type: BoardItemType.folder,
      label: 'Eu Quero',
      systemKey: 'want',
      isSystem: true,
      composeMode: true,
      customLabels: {'en-US': 'My Want'},
    ),
    BoardItem(
      id: 2,
      parentId: 1,
      type: BoardItemType.card,
      label: 'Água',
      systemKey: 'water',
      isSystem: true,
      image: 'local://agua.png',
      audioPath: 'local://agua.m4a',
      alarmTime: '07:30',
    ),
  ];

  test('exporta envelope TalkToYou v3 compatível com web', () {
    final json = service.exportToJson(
      items,
      language: LanguageCode.enUs,
      exportedAt: DateTime.utc(2026, 7, 3, 12),
    );
    final decoded = jsonDecode(json) as Map<String, Object?>;

    expect(decoded['app'], 'TalkToYou');
    expect(decoded['version'], 3);
    expect(decoded['language'], 'en-US');
    expect(decoded['exportedAt'], '2026-07-03T12:00:00.000Z');

    final exportedItems = decoded['items'] as List;
    expect(exportedItems, hasLength(2));
    expect((exportedItems.last as Map)['type'], 'card');
    expect((exportedItems.last as Map)['audioPath'], 'local://agua.m4a');
  });

  test('importa envelope v3 preservando campos relevantes', () {
    final json = service.exportToJson(items);
    final imported = service.importFromJson(json);

    expect(imported, hasLength(2));
    expect(imported.first.type, BoardItemType.folder);
    expect(imported.first.customLabels['en-US'], 'My Want');
    expect(imported.last.parentId, 1);
    expect(imported.last.image, 'local://agua.png');
    expect(imported.last.alarmTime, '07:30');
  });

  test('importa formato legado com array de items', () {
    final imported = service.importFromJson(
      jsonEncode([
        {'id': 1, 'parentId': 0, 'type': 'folder', 'label': 'Raiz'},
      ]),
    );

    expect(imported.single.label, 'Raiz');
  });

  test('rejeita backup v3 sem exportedAt', () {
    expect(
      () => service.importFromJson(
        jsonEncode({
          'app': 'TalkToYou',
          'version': 3,
          'items': [
            {'id': 1, 'parentId': 0, 'type': 'folder', 'label': 'Raiz'},
          ],
        }),
      ),
      throwsA(isA<AppFailure>()),
    );
  });

  test('rejeita hierarquia com pai inexistente', () {
    expect(
      () => service.importFromJson(
        jsonEncode({
          'app': 'TalkToYou',
          'version': 3,
          'exportedAt': '2026-07-03T12:00:00.000Z',
          'items': [
            {'id': 2, 'parentId': 1, 'type': 'card', 'label': 'Órfão'},
          ],
        }),
      ),
      throwsA(isA<AppFailure>()),
    );
  });
}
