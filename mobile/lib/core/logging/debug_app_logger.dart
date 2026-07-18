/**
 * @file debug_app_logger.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description implementação de logger para builds de desenvolvimento
 * @motivation Facilitar diagnóstico local sem vazar conteúdo sensível dos cards ou backups.
 */

import 'package:flutter/foundation.dart';

import 'app_logger.dart';

/// Logger que imprime apenas metadados seguros em modo debug.
class DebugAppLogger implements AppLogger {
  @override
  void debug(String event, {Map<String, Object?> context = const {}}) {
    if (kDebugMode) {
      debugPrint('[debug] $event ${context.isEmpty ? '' : context}');
    }
  }

  @override
  void warning(
    String event, {
    Object? error,
    StackTrace? stackTrace,
    Map<String, Object?> context = const {},
  }) {
    if (kDebugMode) {
      debugPrint(
        '[warning] $event type=${error?.runtimeType} ${context.isEmpty ? '' : context}',
      );
    }
  }

  @override
  void error(
    String event,
    Object error,
    StackTrace stackTrace, {
    Map<String, Object?> context = const {},
  }) {
    if (kDebugMode) {
      debugPrint('[error] $event type=${error.runtimeType}');
    }
  }
}
