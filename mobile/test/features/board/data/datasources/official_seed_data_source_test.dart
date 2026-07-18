/**
 * @file official_seed_data_source_test.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description testes do catálogo oficial exportado do PWA
 * @motivation Evitar regressão no vocabulário oficial sincronizado no boot.
 */

import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_you_mobile/features/board/data/seed/official_seed_catalog.dart';
import 'package:talk_to_you_mobile/features/board/domain/entities/board_item.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('catálogo inclui as 10 pastas raiz oficiais', () async {
    final catalog = await OfficialSeedCatalog.load();
    final rootFolders = catalog.items
        .where(
          (item) =>
              (item.parentSystemKey == null || item.parentSystemKey!.isEmpty) &&
              item.type == BoardItemType.folder,
        )
        .toList();

    expect(rootFolders, hasLength(10));
    expect(rootFolders.map((item) => item.systemKey), contains('emergency'));
    expect(rootFolders.map((item) => item.systemKey), contains('want'));
  });

  test('catálogo inclui cards oficiais de telefone de emergência', () async {
    final catalog = await OfficialSeedCatalog.load();

    final emergencyPhones = catalog.items.where(
      (item) => item.type == BoardItemType.emergencyPhone,
    );

    expect(
      emergencyPhones.map((item) => item.systemKey),
      containsAll(['emergency_ligar_mamae', 'emergency_ligar_papai']),
    );
  });

  test('catálogo exportado contém vocabulário completo do PWA', () async {
    final catalog = await OfficialSeedCatalog.load();

    expect(catalog.items.length, greaterThanOrEqualTo(100));
  });
}
