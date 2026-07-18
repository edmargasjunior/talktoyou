/**
 * @file language_code.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description value object para idiomas suportados
 * @motivation Registrar desde a fundação os três idiomas identificados no PWA e impedir códigos arbitrários no domínio.
 */

/// Idiomas oficialmente suportados pelo TalkToYou.
enum LanguageCode {
  /// Português do Brasil.
  ptBr('pt-BR'),

  /// Inglês dos Estados Unidos.
  enUs('en-US'),

  /// Espanhol da Espanha.
  esEs('es-ES');

  const LanguageCode(this.value);

  /// Valor BCP 47 compatível com o PWA.
  final String value;

  /// Resolve um idioma, usando português como fallback.
  static LanguageCode resolve(String? value) {
    return LanguageCode.values.firstWhere(
      (language) => language.value == value,
      orElse: () => LanguageCode.ptBr,
    );
  }
}
