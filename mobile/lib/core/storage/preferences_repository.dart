/**
 * @file preferences_repository.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description contrato para preferências locais do app
 * @motivation Substituir `localStorage` do PWA por uma porta testável de preferências mobile.
 */

/// Contrato de leitura e escrita de preferências simples.
abstract interface class PreferencesRepository {
  /// Lê texto salvo em uma chave.
  Future<String?> readString(String key);

  /// Salva texto em uma chave.
  Future<void> writeString(String key, String value);

  /// Lê valor booleano salvo em uma chave.
  Future<bool?> readBool(String key);

  /// Salva valor booleano em uma chave.
  Future<void> writeBool(String key, bool value);

  /// Remove uma preferência.
  Future<void> remove(String key);
}
