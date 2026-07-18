/**
 * @file sqflite_board_repository.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description repositório persistente da prancha via SQLite
 * @motivation Substituir SeedBoardRepository mantendo o contrato BoardRepository.
 */

import '../../../../core/database/sqflite/sqlite_failure_mapper.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/logging/app_logger.dart';
import '../../domain/entities/board_item.dart';
import '../../domain/entities/board_item_draft.dart';
import '../../domain/repositories/board_repository.dart';
import '../datasources/board_local_data_source.dart';
import '../bootstrap/system_seed_synchronizer.dart';
import '../seed/official_seed_catalog.dart';
import 'board_repository_rules.dart';

/// Implementação persistente de [BoardRepository].
class SqfliteBoardRepository implements BoardRepository {
  /// Cria o repositório SQLite.
  SqfliteBoardRepository({
    required BoardLocalDataSource localDataSource,
    required AppLogger logger,
  }) : _local = localDataSource,
       _logger = logger;

  final BoardLocalDataSource _local;
  final AppLogger _logger;

  @override
  Future<List<BoardItem>> getChildren(int parentId) async {
    try {
      return await _local.getChildren(parentId);
    } catch (error, stackTrace) {
      _logger.error('board.get_children_failed', error, stackTrace);
      throw mapDatabaseFailure(error);
    }
  }

  @override
  Future<BoardItem?> getById(int id) async {
    try {
      return await _local.getById(id);
    } catch (error, stackTrace) {
      _logger.error('board.get_by_id_failed', error, stackTrace);
      throw mapDatabaseFailure(error);
    }
  }

  @override
  Future<List<BoardItem>> getAll() async {
    try {
      return await _local.getAll();
    } catch (error, stackTrace) {
      _logger.error('board.get_all_failed', error, stackTrace);
      throw mapDatabaseFailure(error);
    }
  }

  @override
  Future<BoardItem> create(BoardItemDraft draft) async {
    try {
      await BoardRepositoryRules.validateDraft(this, draft);

      final item = BoardItem(
        id: await _local.nextId(),
        parentId: draft.parentId,
        type: draft.type,
        label: draft.label.trim(),
        image: BoardRepositoryRules.trimToNull(draft.image),
        audioPath: BoardRepositoryRules.trimToNull(draft.audioPath),
        telephone: draft.type == BoardItemType.emergencyPhone
            ? BoardRepositoryRules.trimToNull(draft.telephone)
            : null,
        alarmTime: BoardRepositoryRules.resolveAlarmTime(draft),
        composeMode: draft.type == BoardItemType.folder && draft.composeMode,
        customLabels: BoardRepositoryRules.normalizeCustomLabels(
          draft.customLabels,
        ),
        isSystem: false,
      );

      await _local.insert(item);
      return item;
    } on AppFailure {
      rethrow;
    } catch (error, stackTrace) {
      _logger.error('board.create_failed', error, stackTrace);
      throw mapDatabaseFailure(error);
    }
  }

  @override
  Future<BoardItem> update(int id, BoardItemDraft draft) async {
    try {
      final current = await getById(id);

      if (current == null) {
        throw const AppFailure(
          code: 'board.item_not_found',
          message: 'Item não encontrado.',
        );
      }

      await BoardRepositoryRules.validateDraft(this, draft, editingId: id);

      final updated = BoardItem(
        id: current.id,
        parentId: draft.parentId,
        type: draft.type,
        label: draft.label.trim(),
        image: BoardRepositoryRules.trimToNull(draft.image),
        audioPath: BoardRepositoryRules.trimToNull(draft.audioPath),
        alarmTime: BoardRepositoryRules.resolveAlarmTime(draft),
        telephone: draft.type == BoardItemType.emergencyPhone
            ? BoardRepositoryRules.trimToNull(draft.telephone)
            : null,
        composeMode: draft.type == BoardItemType.folder && draft.composeMode,
        systemKey: current.systemKey,
        isSystem: current.isSystem,
        customLabels: BoardRepositoryRules.normalizeCustomLabels(
          draft.customLabels,
        ),
        emoji: current.emoji,
      );

      await _local.update(updated);
      return updated;
    } on AppFailure {
      rethrow;
    } catch (error, stackTrace) {
      _logger.error('board.update_failed', error, stackTrace);
      throw mapDatabaseFailure(error);
    }
  }

  @override
  Future<void> deleteRecursive(int id) async {
    try {
      if (await getById(id) == null) {
        throw const AppFailure(
          code: 'board.item_not_found',
          message: 'Item não encontrado.',
        );
      }

      final allItems = await _local.getAll();
      final idsToDelete = <int>{id};
      var changed = true;

      while (changed) {
        changed = false;
        for (final item in allItems) {
          if (idsToDelete.contains(item.parentId) && idsToDelete.add(item.id)) {
            changed = true;
          }
        }
      }

      await _local.deleteIds(idsToDelete);
    } on AppFailure {
      rethrow;
    } catch (error, stackTrace) {
      _logger.error('board.delete_failed', error, stackTrace);
      throw mapDatabaseFailure(error);
    }
  }

  @override
  Future<void> replaceAll(List<BoardItem> items) async {
    try {
      BoardRepositoryRules.validateReplacementItems(items);
      await _local.replaceAll(items);
    } on AppFailure {
      rethrow;
    } catch (error, stackTrace) {
      _logger.error('board.replace_all_failed', error, stackTrace);
      throw mapDatabaseFailure(error);
    }
  }

  @override
  Future<void> resetToSeed() async {
    try {
      await _local.deleteAll();
      final catalog = await OfficialSeedCatalog.load();
      await SystemSeedSynchronizer(
        localDataSource: _local,
        catalog: catalog,
      ).sync();
    } catch (error, stackTrace) {
      _logger.error('board.reset_to_seed_failed', error, stackTrace);
      throw mapDatabaseFailure(error);
    }
  }

  @override
  Future<bool> wouldCreateCycle({
    required int itemId,
    required int newParentId,
  }) async {
    if (newParentId == 0) {
      return false;
    }

    if (newParentId == itemId) {
      return true;
    }

    var currentParent = newParentId;

    while (currentParent != 0) {
      if (currentParent == itemId) {
        return true;
      }

      final parent = await getById(currentParent);
      if (parent == null) {
        return false;
      }

      currentParent = parent.parentId;
    }

    return false;
  }
}
