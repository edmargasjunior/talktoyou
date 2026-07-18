/**
 * @file talk_to_you_versions.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description versões técnicas do aplicativo mobile
 * @motivation Preservar a separação do PWA entre versão do app, versão do seed e versão do schema para evoluir sem apagar personalizações terapêuticas.
 */

/// Versões técnicas atuais do TalkToYou Mobile.
abstract final class TalkToYouVersions {
  /// Versão semântica inicial do runtime mobile.
  static const appVersion = '1.0.0';

  /// Versão inicial do conteúdo oficial espelhada do PWA analisado.
  static const seedVersion = '1.0.1';

  /// Versão inicial planejada do schema local mobile.
  static const databaseSchemaVersion = 1;
}
