/**
 * @file app_failure.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description falha semântica comum entre camadas
 * @motivation Evitar lançar strings soltas ou exceções de infraestrutura diretamente para a UI.
 */

/// Erro de domínio/aplicação com código estável e mensagem amigável.
class AppFailure {
  /// Cria uma falha de aplicação.
  const AppFailure({required this.code, required this.message, this.cause});

  /// Código estável para logs, testes e futuras traduções.
  final String code;

  /// Mensagem humana em idioma padrão até a camada de i18n ser implementada.
  final String message;

  /// Erro original de infraestrutura, quando existir.
  final Object? cause;
}
