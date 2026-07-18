/**
 * @file reset_providers.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description providers do reset total de dados
 * @motivation Expor AppDataResetService para controllers e telas administrativas.
 */

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/board/presentation/providers/board_providers.dart';
import '../logging/logging_providers.dart';
import '../storage/app_media_storage.dart';
import '../storage/path_provider_media_storage.dart';
import 'app_data_reset_service.dart';
import '../../features/learning/presentation/providers/learning_providers.dart';
import '../../features/settings/presentation/providers/settings_providers.dart';

/// Provider do armazenamento privado de mídia.
final appMediaStorageProvider = Provider<AppMediaStorage>((ref) {
  return PathProviderMediaStorage();
});

/// Provider do serviço de reset total.
final appDataResetServiceProvider = Provider<AppDataResetService>((ref) {
  return AppDataResetService(
    boardRepository: ref.watch(boardRepositoryProvider),
    preferencesRepository: ref.watch(preferencesRepositoryProvider),
    mediaStorage: ref.watch(appMediaStorageProvider),
    alarmScheduler: ref.watch(alarmSchedulerProvider),
    logger: ref.watch(appLoggerProvider),
  );
});

/// Controller de reset total com invalidação de providers dependentes.
final appDataResetControllerProvider = Provider<AppDataResetController>((ref) {
  return AppDataResetController(ref);
});

/// Orquestra reset total e invalidação de estado em memória.
class AppDataResetController {
  /// Cria o controller.
  const AppDataResetController(this._ref);

  final Ref _ref;

  /// Executa reset total e invalida providers dependentes.
  Future<void> resetTotal() async {
    await _ref.read(appDataResetServiceProvider).resetTotal();
    _ref.read(boardRevisionProvider.notifier).bump();
    _ref.invalidate(settingsControllerProvider);
    _ref.invalidate(learningControllerProvider);
  }
}
