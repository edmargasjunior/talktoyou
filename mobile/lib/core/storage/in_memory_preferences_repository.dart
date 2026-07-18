/**
 * @file in_memory_preferences_repository.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description implementação em memória do repositório de preferências
 * @motivation Habilitar leitura/escrita de preferências testável enquanto o armazenamento nativo (shared_preferences) aguarda desbloqueio de plugins.
 */

import 'preferences_repository.dart';

/// Implementação de [PreferencesRepository] baseada em mapa em memória.
///
/// Mantém a mesma porta de domínio da futura implementação persistente. Quando o
/// ambiente permitir plugins nativos, será substituída por `shared_preferences`
/// sem alterar controllers ou UI.
class InMemoryPreferencesRepository implements PreferencesRepository {
  /// Cria o repositório com valores iniciais opcionais (útil em testes).
  InMemoryPreferencesRepository({Map<String, Object>? initialValues})
    : _store = {...?initialValues};

  final Map<String, Object> _store;

  @override
  Future<String?> readString(String key) async {
    final value = _store[key];
    return value is String ? value : null;
  }

  @override
  Future<void> writeString(String key, String value) async {
    _store[key] = value;
  }

  @override
  Future<bool?> readBool(String key) async {
    final value = _store[key];
    return value is bool ? value : null;
  }

  @override
  Future<void> writeBool(String key, bool value) async {
    _store[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    _store.remove(key);
  }
}
