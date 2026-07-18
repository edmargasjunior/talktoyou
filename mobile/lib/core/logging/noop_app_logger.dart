/**
 * @file noop_app_logger.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description logger silencioso para testes e builds de produção
 * @motivation Evitar ruído em testes automatizados sem perder a porta de logging.
 */

import 'app_logger.dart';

/// Implementação que não emite logs.
class NoopAppLogger implements AppLogger {
  @override
  void debug(String event, {Map<String, Object?> context = const {}}) {}

  @override
  void warning(
    String event, {
    Object? error,
    StackTrace? stackTrace,
    Map<String, Object?> context = const {},
  }) {}

  @override
  void error(
    String event,
    Object error,
    StackTrace stackTrace, {
    Map<String, Object?> context = const {},
  }) {}
}
