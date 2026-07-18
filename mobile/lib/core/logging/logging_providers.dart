/**
 * @file logging_providers.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description providers de logging da aplicação
 * @motivation Permitir sobrescrita do logger no bootstrap e em testes.
 */

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_logger.dart';
import 'debug_app_logger.dart';

/// Provider do logger atual da aplicação.
final appLoggerProvider = Provider<AppLogger>((ref) {
  return DebugAppLogger();
});
