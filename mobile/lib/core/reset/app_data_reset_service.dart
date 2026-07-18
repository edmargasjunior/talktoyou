/**
 * @file app_data_reset_service.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description reset total de dados locais do usuário
 * @motivation Garantir eliminação ponta a ponta de dados pessoais conforme LGPD.
 */

import '../errors/app_failure.dart';
import '../logging/app_logger.dart';
import '../platform/platform_services.dart';
import '../storage/app_media_storage.dart';
import '../storage/preferences_repository.dart';
import '../../features/board/domain/repositories/board_repository.dart';
import '../../features/learning/presentation/providers/learning_providers.dart';
import '../../features/settings/presentation/providers/settings_providers.dart';

/// Orquestra limpeza total de dados locais do usuário.
class AppDataResetService {
  /// Cria o serviço de reset.
  const AppDataResetService({
    required BoardRepository boardRepository,
    required PreferencesRepository preferencesRepository,
    required AppMediaStorage mediaStorage,
    required AlarmScheduler alarmScheduler,
    required AppLogger logger,
  }) : _boardRepository = boardRepository,
       _preferencesRepository = preferencesRepository,
       _mediaStorage = mediaStorage,
       _alarmScheduler = alarmScheduler,
       _logger = logger;

  final BoardRepository _boardRepository;
  final PreferencesRepository _preferencesRepository;
  final AppMediaStorage _mediaStorage;
  final AlarmScheduler _alarmScheduler;
  final AppLogger _logger;

  /// Remove prancha, preferências, mídia e alarmes do usuário.
  Future<void> resetTotal() async {
    try {
      final currentItems = await _boardRepository.getAll();

      for (final item in currentItems) {
        await _alarmScheduler.cancel(item.id);
      }

      await _mediaStorage.deleteAllUserMedia();
      await _clearKnownPreferences();
      await _boardRepository.resetToSeed();
    } catch (error, stackTrace) {
      _logger.error('reset.total_failed', error, stackTrace);
      throw const AppFailure(
        code: 'reset.total_failed',
        message: 'Não foi possível concluir a limpeza total dos dados.',
      );
    }
  }

  Future<void> _clearKnownPreferences() async {
    const keys = [
      SettingsKeys.gridSize,
      SettingsKeys.debounce,
      SettingsKeys.voice,
      SettingsKeys.speechRate,
      SettingsKeys.speechPitch,
      SettingsKeys.language,
      LearningKeys.enabled,
      LearningKeys.selectedFolder,
      'talktoyou_applied_seed_version',
    ];

    for (final key in keys) {
      await _preferencesRepository.remove(key);
    }
  }
}
