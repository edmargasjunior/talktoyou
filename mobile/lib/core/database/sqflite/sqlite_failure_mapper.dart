/**
 * @file sqlite_failure_mapper.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description mapeamento de exceções SQLite para AppFailure
 * @motivation Converter falhas técnicas em mensagens seguras para a UI.
 */

import 'package:sqflite/sqflite.dart';

import '../../errors/app_failure.dart';

/// Converte exceções de banco em falhas de domínio seguras.
AppFailure mapDatabaseFailure(Object error) {
  if (error is DatabaseException) {
    if (error.isDatabaseClosedError()) {
      return AppFailure(
        code: 'database.closed',
        message: 'O armazenamento local não está disponível no momento.',
        cause: error,
      );
    }

    if (error.isNoSuchTableError()) {
      return AppFailure(
        code: 'database.schema_invalid',
        message: 'O banco local precisa ser reparado.',
        cause: error,
      );
    }
  }

  return AppFailure(
    code: 'database.unexpected',
    message: 'Não foi possível acessar os dados locais.',
    cause: error,
  );
}

/// Converte exceções de preferências em falhas de domínio seguras.
AppFailure mapPreferencesFailure(Object error) {
  return AppFailure(
    code: 'preferences.unexpected',
    message: 'Não foi possível acessar as preferências locais.',
    cause: error,
  );
}
