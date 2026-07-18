/**
 * @file sanitize_phone_number.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description caso de uso para sanitizar número de telefone
 * @motivation Garantir discagem segura: apenas dígitos e um '+' inicial, evitando chamadas com entrada inválida.
 */

/// Sanitiza um número de telefone para discagem segura via `tel:`.
class SanitizePhoneNumber {
  /// Retorna o número apenas com dígitos (e '+' inicial), ou `null` se inválido.
  ///
  /// Números vazios ou sem dígitos retornam `null`, garantindo que a UI não
  /// tente discar quando o telefone não está configurado.
  String? call(String? raw) {
    if (raw == null) {
      return null;
    }

    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return null;
    }

    final hasPlusPrefix = trimmed.startsWith('+');
    final digits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');

    if (digits.isEmpty) {
      return null;
    }

    return hasPlusPrefix ? '+$digits' : digits;
  }
}
