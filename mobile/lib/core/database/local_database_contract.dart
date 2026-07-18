/**
 * @file local_database_contract.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description contratos da persistência local mobile
 * @motivation Substituir IndexedDB/Dexie por uma porta de banco local nativa, mantendo compatibilidade funcional com o modelo `items` do PWA.
 */

/// Contrato mínimo para banco local transacional.
///
/// A implementação concreta será conectada quando o ambiente aceitar plugins
/// nativos. A estratégia definitiva é SQLite local com migrações versionadas e
/// repositórios por feature.
abstract interface class LocalDatabase {
  /// Versão atual do schema local.
  int get schemaVersion;

  /// Inicializa o banco e aplica migrações pendentes.
  Future<void> open();

  /// Fecha recursos mantidos pelo banco.
  Future<void> close();
}

/// Contrato para migração versionada de schema.
abstract interface class DatabaseMigration {
  /// Versão de origem da migração.
  int get fromVersion;

  /// Versão de destino da migração.
  int get toVersion;

  /// Executa a migração.
  Future<void> migrate(LocalDatabase database);
}
