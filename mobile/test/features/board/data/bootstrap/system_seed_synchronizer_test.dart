/**
 * @file system_seed_synchronizer_test.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description testes da sincronização versionada do seed oficial
 * @motivation Validar boot, hierarquia, anti-ciclo e exclusão em cascata.
 */

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:talk_to_you_mobile/core/database/sqflite/talk_to_you_database.dart';
import 'package:talk_to_you_mobile/core/logging/noop_app_logger.dart';
import 'package:talk_to_you_mobile/features/board/data/bootstrap/system_seed_synchronizer.dart';
import 'package:talk_to_you_mobile/features/board/data/datasources/sqflite_board_local_data_source.dart';
import 'package:talk_to_you_mobile/features/board/data/repositories/sqflite_board_repository.dart';
import 'package:talk_to_you_mobile/features/board/data/seed/official_seed_catalog.dart';
import 'package:talk_to_you_mobile/features/board/domain/entities/board_item.dart';
import 'package:talk_to_you_mobile/features/board/domain/entities/board_item_draft.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late SqfliteBoardRepository repository;
  late SqfliteBoardLocalDataSource localDataSource;
  late TalkToYouDatabase database;

  setUp(() async {
    database = await TalkToYouDatabase.openInMemory();
    localDataSource = SqfliteBoardLocalDataSource(database.database);
    repository = SqfliteBoardRepository(
      localDataSource: localDataSource,
      logger: NoopAppLogger(),
    );
    final catalog = await OfficialSeedCatalog.load();
    await SystemSeedSynchronizer(
      localDataSource: localDataSource,
      catalog: catalog,
    ).sync();
  });

  tearDown(() async {
    await database.close();
  });

  test('injeta vocabulário oficial completo no primeiro boot', () async {
    final catalog = await OfficialSeedCatalog.load();
    final all = await repository.getAll();

    expect(all.length, catalog.items.length);
    expect(await localDataSource.countSystemItems(), catalog.items.length);
  });

  test('cria card customizado e move para outra pasta', () async {
    final foodFolder = (await repository.getChildren(0))
        .firstWhere((item) => item.systemKey == 'food');

    final created = await repository.create(
      const BoardItemDraft(
        parentId: 0,
        type: BoardItemType.card,
        label: 'Card Teste',
      ),
    );

    final moved = await repository.update(
      created.id,
      BoardItemDraft(
        parentId: foodFolder.id,
        type: BoardItemType.card,
        label: 'Card Teste',
      ),
    );

    expect(moved.parentId, foodFolder.id);
    expect(
      (await repository.getChildren(foodFolder.id))
          .any((item) => item.id == created.id),
      isTrue,
    );
  });

  test('bloqueia ciclo ao mover pasta para subpasta', () async {
    final wantFolder = (await repository.getChildren(0))
        .firstWhere((item) => item.systemKey == 'want');
    final child = (await repository.getChildren(wantFolder.id)).first;

    expect(
      await repository.wouldCreateCycle(
        itemId: wantFolder.id,
        newParentId: child.id,
      ),
      isTrue,
    );
  });

  test('exclui pasta e toda a subárvore em cascata', () async {
    final wantFolder = (await repository.getChildren(0))
        .firstWhere((item) => item.systemKey == 'want');
    final descendantsBefore = await repository.getChildren(wantFolder.id);

    expect(descendantsBefore, isNotEmpty);

    await repository.deleteRecursive(wantFolder.id);

    expect(await repository.getById(wantFolder.id), isNull);
    expect(await repository.getChildren(wantFolder.id), isEmpty);
  });
}
