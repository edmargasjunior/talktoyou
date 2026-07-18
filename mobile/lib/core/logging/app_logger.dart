/**
 * @file app_logger.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description contrato de logging seguro para diagnóstico local
 * @motivation Registrar falhas técnicas sem expor dados sensíveis do usuário na UI ou nos logs.
 */

/// Contrato mínimo de logging da aplicação.
abstract interface class AppLogger {
  /// Registra evento de depuração.
  void debug(String event, {Map<String, Object?> context = const {}});

  /// Registra aviso recuperável.
  void warning(
    String event, {
    Object? error,
    StackTrace? stackTrace,
    Map<String, Object?> context = const {},
  });

  /// Registra erro não recuperável.
  void error(
    String event,
    Object error,
    StackTrace stackTrace, {
    Map<String, Object?> context = const {},
  });
}
