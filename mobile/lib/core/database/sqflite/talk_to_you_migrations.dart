/**
 * @file talk_to_you_migrations.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description migrações versionadas do SQLite local
 * @motivation Evoluir o schema sem apagar personalizações do usuário.
 */

import 'package:sqflite/sqflite.dart';

/// Executa migrações do banco local.
abstract final class TalkToYouMigrations {
  /// Aplica migrações entre versões do schema.
  static Future<void> run(Database db, int oldVersion, int newVersion) async {
    for (var version = oldVersion + 1; version <= newVersion; version++) {
      await _migrateTo(db, version);
    }
  }

  static Future<void> _migrateTo(Database db, int version) async {
    switch (version) {
      case 1:
        return;
      default:
        throw UnsupportedError('Migração não suportada para versão $version.');
    }
  }
}
