/**
 * @file sqflite_board_local_data_source.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description datasource SQLite da prancha
 * @motivation Persistir itens da prancha com transações e índices locais.
 */

import 'package:sqflite/sqflite.dart';

import '../../../../core/database/talk_to_you_schema.dart';
import '../../domain/entities/board_item.dart';
import '../models/board_item_model.dart';
import 'board_local_data_source.dart';

/// Implementação SQLite de [BoardLocalDataSource].
class SqfliteBoardLocalDataSource implements BoardLocalDataSource {
  /// Cria o datasource com uma instância aberta.
  const SqfliteBoardLocalDataSource(this._database);

  final Database _database;

  @override
  Future<List<BoardItem>> getChildren(int parentId) async {
    final rows = await _database.query(
      TalkToYouSchema.itemsTable,
      where: '${TalkToYouSchema.parentId} = ?',
      whereArgs: [parentId],
      orderBy: '${TalkToYouSchema.id} ASC',
    );

    return rows.map(BoardItemModel.fromMap).toList();
  }

  @override
  Future<BoardItem?> getById(int id) async {
    final rows = await _database.query(
      TalkToYouSchema.itemsTable,
      where: '${TalkToYouSchema.id} = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (rows.isEmpty) {
      return null;
    }

    return BoardItemModel.fromMap(rows.first);
  }

  @override
  Future<List<BoardItem>> getAll() async {
    final rows = await _database.query(
      TalkToYouSchema.itemsTable,
      orderBy:
          '${TalkToYouSchema.parentId} ASC, ${TalkToYouSchema.id} ASC',
    );

    return rows.map(BoardItemModel.fromMap).toList();
  }

  @override
  Future<void> insert(BoardItem item) async {
    await _database.insert(
      TalkToYouSchema.itemsTable,
      BoardItemModel(entity: item).toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  @override
  Future<void> update(BoardItem item) async {
    final updated = await _database.update(
      TalkToYouSchema.itemsTable,
      BoardItemModel(entity: item).toMap(),
      where: '${TalkToYouSchema.id} = ?',
      whereArgs: [item.id],
    );

    if (updated == 0) {
      throw StateError('Item ${item.id} não encontrado para atualização.');
    }
  }

  @override
  Future<void> deleteIds(Set<int> ids) async {
    if (ids.isEmpty) {
      return;
    }

    final placeholders = List.filled(ids.length, '?').join(', ');

    await _database.delete(
      TalkToYouSchema.itemsTable,
      where: '${TalkToYouSchema.id} IN ($placeholders)',
      whereArgs: ids.toList(),
    );
  }

  @override
  Future<void> replaceAll(List<BoardItem> items) async {
    await _database.transaction((txn) async {
      await txn.delete(TalkToYouSchema.itemsTable);

      for (final item in items) {
        await txn.insert(
          TalkToYouSchema.itemsTable,
          BoardItemModel(entity: item).toMap(),
        );
      }
    });
  }

  @override
  Future<void> clearAndInsertSeed(List<BoardItem> seed) async {
    await _database.transaction((txn) async {
      await txn.delete(TalkToYouSchema.itemsTable);

      for (final item in seed) {
        await txn.insert(
          TalkToYouSchema.itemsTable,
          BoardItemModel(entity: item).toMap(),
        );
      }
    });
  }

  @override
  Future<int> nextId() async {
    final result = await _database.rawQuery(
      'SELECT MAX(${TalkToYouSchema.id}) AS max_id FROM ${TalkToYouSchema.itemsTable}',
    );

    final maxId = result.first['max_id'];

    if (maxId == null) {
      return 1;
    }

    return (maxId as int) + 1;
  }

  @override
  Future<int> countItems() async {
    final result = Sqflite.firstIntValue(
      await _database.rawQuery(
        'SELECT COUNT(*) FROM ${TalkToYouSchema.itemsTable}',
      ),
    );

    return result ?? 0;
  }

  @override
  Future<int> countSystemItems() async {
    final result = Sqflite.firstIntValue(
      await _database.rawQuery(
        'SELECT COUNT(*) FROM ${TalkToYouSchema.itemsTable} '
        'WHERE ${TalkToYouSchema.systemKey} IS NOT NULL '
        'AND ${TalkToYouSchema.systemKey} != ?',
        [''],
      ),
    );

    return result ?? 0;
  }

  @override
  Future<void> deleteAll() async {
    await _database.delete(TalkToYouSchema.itemsTable);
  }
}
