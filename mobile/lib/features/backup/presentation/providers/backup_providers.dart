/**
 * @file backup_providers.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description providers do fluxo de backup, restauração e limpeza
 * @motivation Coordenar exportação/importação JSON v3 com rollback e atualização da UI.
 */

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/reset/reset_providers.dart';
import '../../../board/domain/entities/board_item.dart';
import '../../../board/domain/repositories/board_repository.dart';
import '../../../board/presentation/providers/board_providers.dart';
import '../../../settings/domain/entities/app_settings.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../../data/board_backup_service.dart';

/// Provider do serviço puro de backup.
final boardBackupServiceProvider = Provider<BoardBackupService>((ref) {
  return BoardBackupService();
});

/// Provider do controller de backup.
final boardBackupControllerProvider = Provider<BoardBackupController>((ref) {
  return BoardBackupController(ref);
});

/// Coordena backup/restauração com repositório, rollback e revisão da prancha.
class BoardBackupController {
  /// Cria o controller.
  const BoardBackupController(this._ref);

  final Ref _ref;

  BoardRepository get _repository => _ref.read(boardRepositoryProvider);

  BoardBackupService get _service => _ref.read(boardBackupServiceProvider);

  AppSettings get _settings =>
      _ref.read(settingsControllerProvider).value ?? const AppSettings();

  /// Exporta a prancha atual para JSON TalkToYou v3.
  Future<String> exportJson() async {
    final items = await _repository.getAll();
    return _service.exportToJson(items, language: _settings.language);
  }

  /// Importa JSON de backup, substituindo a prancha com rollback em erro.
  Future<void> importJson(String rawJson) async {
    final snapshot = await _repository.getAll();
    final importedItems = _service.importFromJson(rawJson);

    try {
      await _repository.replaceAll(importedItems);
      await _resyncAlarms(previous: snapshot, current: importedItems);
      _bumpRevision();
    } catch (error) {
      await _rollback(snapshot);

      if (error is AppFailure) {
        rethrow;
      }

      throw const AppFailure(
        code: 'backup.import_failed',
        message:
            'A importação falhou. Seus dados anteriores foram restaurados.',
      );
    }
  }

  /// Limpa dados da prancha e restaura o seed oficial.
  Future<void> resetToSeed() async {
    final snapshot = await _repository.getAll();

    try {
      await _repository.resetToSeed();
      await _resyncAlarms(
        previous: snapshot,
        current: await _repository.getAll(),
      );
      _bumpRevision();
    } catch (error) {
      await _rollback(snapshot);
      rethrow;
    }
  }

  /// Elimina todos os dados locais do usuário (LGPD).
  Future<void> resetTotal() async {
    final snapshot = await _repository.getAll();

    try {
      await _ref.read(appDataResetControllerProvider).resetTotal();
      await _resyncAlarms(
        previous: snapshot,
        current: await _repository.getAll(),
      );
    } catch (error) {
      await _rollback(snapshot);
      rethrow;
    }
  }

  Future<void> _rollback(List<BoardItem> snapshot) async {
    await _repository.replaceAll(snapshot);
    await _resyncAlarms(previous: const [], current: snapshot);
    _bumpRevision();
  }

  Future<void> _resyncAlarms({
    required List<BoardItem> previous,
    required List<BoardItem> current,
  }) async {
    final scheduler = _ref.read(alarmSchedulerProvider);

    for (final item in previous) {
      await scheduler.cancel(item.id);
    }

    for (final item in current) {
      final alarm = item.alarmTime?.trim();

      if (alarm != null && alarm.isNotEmpty) {
        await scheduler.schedule(
          itemId: item.id,
          time: alarm,
          label: item.label,
        );
      }
    }
  }

  void _bumpRevision() {
    _ref.read(boardRevisionProvider.notifier).bump();
  }
}
