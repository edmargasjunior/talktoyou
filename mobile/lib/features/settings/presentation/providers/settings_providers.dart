/**
 * @file settings_providers.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description providers e controller das preferências do usuário
 * @motivation Substituir o acesso direto a localStorage do PWA por um controller testável e desacoplado da tecnologia de armazenamento.
 */

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/domain/value_objects/language_code.dart';
import '../../../../core/storage/in_memory_preferences_repository.dart';
import '../../../../core/storage/preferences_repository.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/entities/board_grid_size.dart';

/// Chaves de preferências, alinhadas às chaves do PWA para continuidade.
abstract final class SettingsKeys {
  /// Preferência de tamanho de grade.
  static const gridSize = 'talktoyou_grid_pref';

  /// Preferência de proteção contra toques repetidos.
  static const debounce = 'talktoyou_debounce';

  /// Nome da voz preferida.
  static const voice = 'talktoyou_voice';

  /// Velocidade de fala.
  static const speechRate = 'talktoyou_rate';

  /// Tom de fala.
  static const speechPitch = 'talktoyou_pitch';

  /// Idioma do aplicativo.
  static const language = 'talktoyou_language';
}

/// Provider do repositório de preferências atual.
final preferencesRepositoryProvider = Provider<PreferencesRepository>((ref) {
  return InMemoryPreferencesRepository();
});

/// Controller assíncrono das preferências do usuário.
final settingsControllerProvider =
    AsyncNotifierProvider<SettingsController, AppSettings>(
      SettingsController.new,
    );

/// Notifier que carrega e persiste as preferências do usuário.
class SettingsController extends AsyncNotifier<AppSettings> {
  PreferencesRepository get _prefs => ref.read(preferencesRepositoryProvider);

  @override
  Future<AppSettings> build() async {
    final grid = await _prefs.readString(SettingsKeys.gridSize);
    final debounce = await _prefs.readBool(SettingsKeys.debounce);
    final voice = await _prefs.readString(SettingsKeys.voice);
    final rate = await _prefs.readString(SettingsKeys.speechRate);
    final pitch = await _prefs.readString(SettingsKeys.speechPitch);
    final language = await _prefs.readString(SettingsKeys.language);

    final voiceName = (voice != null && voice.trim().isNotEmpty)
        ? voice.trim()
        : null;

    return AppSettings(
      gridSize: BoardGridSize.fromStorage(grid),
      debounceEnabled: debounce ?? false,
      voiceName: voiceName,
      speechRate: double.tryParse(rate ?? '') ?? kDefaultSpeechRate,
      speechPitch: double.tryParse(pitch ?? '') ?? kDefaultSpeechPitch,
      language: LanguageCode.resolve(language),
    );
  }

  /// Atualiza e persiste o tamanho de grade.
  Future<void> setGridSize(BoardGridSize size) async {
    await _prefs.writeString(SettingsKeys.gridSize, size.storageValue);

    final current = state.value ?? const AppSettings();
    state = AsyncData(current.copyWith(gridSize: size));
  }

  /// Atualiza e persiste a proteção contra toques repetidos.
  Future<void> setDebounceEnabled(bool enabled) async {
    await _prefs.writeBool(SettingsKeys.debounce, enabled);

    final current = state.value ?? const AppSettings();
    state = AsyncData(current.copyWith(debounceEnabled: enabled));
  }

  /// Atualiza e persiste o nome da voz preferida (vazio limpa a preferência).
  Future<void> setVoiceName(String? voiceName) async {
    final normalized = voiceName?.trim();
    final isEmpty = normalized == null || normalized.isEmpty;

    if (isEmpty) {
      await _prefs.remove(SettingsKeys.voice);
    } else {
      await _prefs.writeString(SettingsKeys.voice, normalized);
    }

    final current = state.value ?? const AppSettings();
    state = AsyncData(
      current.copyWith(voiceName: normalized, clearVoiceName: isEmpty),
    );
  }

  /// Atualiza e persiste a velocidade de fala.
  Future<void> setSpeechRate(double rate) async {
    await _prefs.writeString(SettingsKeys.speechRate, rate.toString());

    final current = state.value ?? const AppSettings();
    state = AsyncData(current.copyWith(speechRate: rate));
  }

  /// Atualiza e persiste o tom de fala.
  Future<void> setSpeechPitch(double pitch) async {
    await _prefs.writeString(SettingsKeys.speechPitch, pitch.toString());

    final current = state.value ?? const AppSettings();
    state = AsyncData(current.copyWith(speechPitch: pitch));
  }

  /// Atualiza e persiste o idioma do aplicativo.
  Future<void> setLanguage(LanguageCode language) async {
    await _prefs.writeString(SettingsKeys.language, language.value);

    final current = state.value ?? const AppSettings();
    state = AsyncData(current.copyWith(language: language));
  }
}
