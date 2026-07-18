/**
 * @file board_backup_controller_test.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description testes do controller de backup
 * @motivation Garantir exportação, importação e rollback lógico antes da persistência nativa.
 */

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_you_mobile/core/errors/app_failure.dart';
import 'package:talk_to_you_mobile/features/backup/data/board_backup_service.dart';
import 'package:talk_to_you_mobile/features/backup/presentation/providers/backup_providers.dart';
import 'package:talk_to_you_mobile/features/board/data/repositories/seed_board_repository.dart';
import 'package:talk_to_you_mobile/features/board/domain/entities/board_item.dart';
import 'package:talk_to_you_mobile/features/board/domain/repositories/board_repository.dart';
import 'package:talk_to_you_mobile/features/board/presentation/providers/board_providers.dart';

void main() {
  test('exporta JSON a partir do repositório atual', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final json = await container
        .read(boardBackupControllerProvider)
        .exportJson();

    expect(json, contains('"app": "TalkToYou"'));
    expect(json, contains('"version": 3'));
    expect(json, contains('"items"'));
  });

  test('importa JSON substituindo a prancha', () async {
    final repository = SeedBoardRepository();
    final container = ProviderContainer(
      overrides: [boardRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    final service = BoardBackupService();

    final json = service.exportToJson([
      const BoardItem(
        id: 1,
        parentId: 0,
        type: BoardItemType.folder,
        label: 'Nova raiz',
      ),
    ]);

    await container.read(boardBackupControllerProvider).importJson(json);

    final all = await repository.getAll();
    expect(all, hasLength(1));
    expect(all.single.label, 'Nova raiz');
  });

  test('faz rollback quando replaceAll falha após snapshot', () async {
    final repository = _FailingReplaceRepository();
    final container = ProviderContainer(
      overrides: [boardRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    final service = BoardBackupService();

    final json = service.exportToJson([
      const BoardItem(
        id: 99,
        parentId: 0,
        type: BoardItemType.folder,
        label: 'Importado',
      ),
    ]);

    await expectLater(
      () => container.read(boardBackupControllerProvider).importJson(json),
      throwsA(isA<AppFailure>()),
    );

    final all = await repository.getAll();
    expect(all.single.id, 1);
    expect(all.single.label, 'Original');
    expect(repository.rollbackCalled, isTrue);
  });
}

class _FailingReplaceRepository implements BoardRepository {
  _FailingReplaceRepository()
    : _items = [
        const BoardItem(
          id: 1,
          parentId: 0,
          type: BoardItemType.folder,
          label: 'Original',
        ),
      ];

  final List<BoardItem> _items;
  bool _shouldFail = true;
  bool rollbackCalled = false;

  @override
  Future<List<BoardItem>> getAll() async => [..._items];

  @override
  Future<void> replaceAll(List<BoardItem> items) async {
    if (_shouldFail) {
      _shouldFail = false;
      throw const AppFailure(code: 'test.failure', message: 'Falha simulada.');
    }

    rollbackCalled = true;
    _items
      ..clear()
      ..addAll(items);
  }

  @override
  Future<void> resetToSeed() async {}

  @override
  Future<BoardItem> create(_) => throw UnimplementedError();

  @override
  Future<void> deleteRecursive(int id) => throw UnimplementedError();

  @override
  Future<BoardItem?> getById(int id) => throw UnimplementedError();

  @override
  Future<List<BoardItem>> getChildren(int parentId) =>
      throw UnimplementedError();

  @override
  Future<BoardItem> update(int id, _) => throw UnimplementedError();

  @override
  Future<bool> wouldCreateCycle({
    required int itemId,
    required int newParentId,
  }) => throw UnimplementedError();
}
