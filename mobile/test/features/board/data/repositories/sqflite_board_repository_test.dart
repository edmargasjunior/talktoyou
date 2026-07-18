/**
 * @file sqflite_board_repository_test.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description testes do repositório SQLite da prancha
 * @motivation Validar persistência real e seed inicial em ambiente de teste.
 */

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:talk_to_you_mobile/core/database/sqflite/talk_to_you_database.dart';
import 'package:talk_to_you_mobile/core/logging/noop_app_logger.dart';
import 'package:talk_to_you_mobile/features/board/data/datasources/sqflite_board_local_data_source.dart';
import 'package:talk_to_you_mobile/features/board/data/seed/official_seed_catalog.dart';
import 'package:talk_to_you_mobile/features/board/data/repositories/sqflite_board_repository.dart';
import 'package:talk_to_you_mobile/features/board/domain/entities/board_item_draft.dart';
import 'package:talk_to_you_mobile/features/board/domain/entities/board_item.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late SqfliteBoardRepository repository;
  late TalkToYouDatabase database;

  setUp(() async {
    database = await TalkToYouDatabase.openInMemory();
    final localDataSource = SqfliteBoardLocalDataSource(database.database);
    repository = SqfliteBoardRepository(
      localDataSource: localDataSource,
      logger: NoopAppLogger(),
    );
    await repository.resetToSeed();
  });

  tearDown(() async {
    await database.close();
  });

  test('persiste seed completo e cria item customizado', () async {
    final catalog = await OfficialSeedCatalog.load();
    final rootChildren = await repository.getChildren(0);

    expect(rootChildren, isNotEmpty);
    expect((await repository.getAll()).length, catalog.items.length);

    final created = await repository.create(
      const BoardItemDraft(
        parentId: 0,
        type: BoardItemType.card,
        label: 'Teste SQLite',
      ),
    );

    final persisted = await repository.getById(created.id);

    expect(persisted?.label, 'Teste SQLite');
  });

  test('replaceAll substitui prancha inteira', () async {
    final replacement = [
      const BoardItem(
        id: 1,
        parentId: 0,
        type: BoardItemType.folder,
        label: 'Nova Raiz',
      ),
    ];

    await repository.replaceAll(replacement);

    final all = await repository.getAll();

    expect(all, hasLength(1));
    expect(all.first.label, 'Nova Raiz');
  });
}
