/**
 * @file shared_preferences_repository.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description implementação persistente de preferências locais
 * @motivation Substituir InMemoryPreferencesRepository por armazenamento nativo.
 */

import 'package:shared_preferences/shared_preferences.dart';

import 'preferences_repository.dart';

/// Implementação de [PreferencesRepository] com SharedPreferences.
class SharedPreferencesRepository implements PreferencesRepository {
  /// Cria o repositório com instância já carregada.
  const SharedPreferencesRepository(this._prefs);

  final SharedPreferences _prefs;

  @override
  Future<String?> readString(String key) async => _prefs.getString(key);

  @override
  Future<void> writeString(String key, String value) async {
    await _prefs.setString(key, value);
  }

  @override
  Future<bool?> readBool(String key) async => _prefs.getBool(key);

  @override
  Future<void> writeBool(String key, bool value) async {
    await _prefs.setBool(key, value);
  }

  @override
  Future<void> remove(String key) async {
    await _prefs.remove(key);
  }

  /// Remove todas as chaves conhecidas do app.
  Future<void> removeAll(Iterable<String> keys) async {
    for (final key in keys) {
      await _prefs.remove(key);
    }
  }

  /// Limpa todas as preferências persistidas.
  Future<void> clearAll() async {
    await _prefs.clear();
  }
}
