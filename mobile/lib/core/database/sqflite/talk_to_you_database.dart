/**
 * @file talk_to_you_database.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description abertura e ciclo de vida do SQLite local
 * @motivation Substituir persistência em memória por banco transacional compatível com o modelo items do PWA.
 */

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../../version/talk_to_you_versions.dart';
import '../talk_to_you_schema.dart';
import 'talk_to_you_migrations.dart';

/// Wrapper fino sobre o banco SQLite do TalkToYou.
class TalkToYouDatabase {
  /// Cria o wrapper com uma instância aberta.
  TalkToYouDatabase({required this.database});

  /// Instância aberta do SQLite.
  final Database database;

  /// Abre o banco local com schema versionado.
  static Future<TalkToYouDatabase> open() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'talk_to_you.db');

    return TalkToYouDatabase(
      database: await _openDatabaseAt(path),
    );
  }

  /// Abre um banco isolado em memória para testes.
  static Future<TalkToYouDatabase> openInMemory() async {
    return TalkToYouDatabase(
      database: await _openDatabaseAt(inMemoryDatabasePath),
    );
  }

  static Future<Database> _openDatabaseAt(String path) async {
    return openDatabase(
      path,
      version: TalkToYouVersions.databaseSchemaVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE ${TalkToYouSchema.itemsTable} (
            ${TalkToYouSchema.id} INTEGER PRIMARY KEY,
            ${TalkToYouSchema.parentId} INTEGER NOT NULL,
            ${TalkToYouSchema.type} TEXT NOT NULL,
            ${TalkToYouSchema.label} TEXT NOT NULL,
            ${TalkToYouSchema.image} TEXT,
            ${TalkToYouSchema.audio} TEXT,
            ${TalkToYouSchema.alarmTime} TEXT,
            ${TalkToYouSchema.telephone} TEXT,
            ${TalkToYouSchema.composeMode} INTEGER NOT NULL DEFAULT 0,
            ${TalkToYouSchema.systemKey} TEXT,
            ${TalkToYouSchema.customLabels} TEXT,
            ${TalkToYouSchema.emoji} TEXT,
            ${TalkToYouSchema.isSystem} INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await db.execute(
          'CREATE INDEX idx_items_parent_id ON ${TalkToYouSchema.itemsTable}(${TalkToYouSchema.parentId})',
        );
        await db.execute(
          'CREATE INDEX idx_items_type ON ${TalkToYouSchema.itemsTable}(${TalkToYouSchema.type})',
        );
        await db.execute(
          'CREATE INDEX idx_items_alarm_time ON ${TalkToYouSchema.itemsTable}(${TalkToYouSchema.alarmTime})',
        );
      },
      onUpgrade: TalkToYouMigrations.run,
    );
  }

  /// Fecha a conexão com o banco.
  Future<void> close() async {
    await database.close();
  }
}
