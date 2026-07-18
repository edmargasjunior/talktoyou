/**
 * @file board_repository_rules.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description regras compartilhadas de validação da prancha
 * @motivation Reutilizar validações entre repositório em memória e SQLite.
 */

import '../../../../core/errors/app_failure.dart';
import '../../domain/entities/board_item.dart';
import '../../domain/entities/board_item_draft.dart';
import '../../domain/repositories/board_repository.dart';
import '../../domain/value_objects/alarm_time.dart';

/// Validações compartilhadas dos repositórios da prancha.
abstract final class BoardRepositoryRules {
  /// Valida rascunho antes de criar/atualizar.
  static Future<void> validateDraft(
    BoardRepository repository,
    BoardItemDraft draft, {
    int? editingId,
  }) async {
    if (draft.label.trim().isEmpty) {
      throw const AppFailure(
        code: 'board.label_required',
        message: 'O nome do item é obrigatório.',
      );
    }

    if (draft.parentId != 0) {
      final parent = await repository.getById(draft.parentId);

      if (parent == null || !parent.isFolder) {
        throw const AppFailure(
          code: 'board.invalid_parent',
          message: 'Selecione uma pasta pai válida.',
        );
      }
    }

    if (editingId != null &&
        draft.type == BoardItemType.folder &&
        await repository.wouldCreateCycle(
          itemId: editingId,
          newParentId: draft.parentId,
        )) {
      throw const AppFailure(
        code: 'board.cycle_blocked',
        message: 'Uma pasta não pode ser movida para dentro dela mesma.',
      );
    }

    final rawAlarm = draft.alarmTime?.trim();
    if (rawAlarm != null &&
        rawAlarm.isNotEmpty &&
        AlarmTime.tryParse(rawAlarm) == null) {
      throw const AppFailure(
        code: 'board.invalid_alarm',
        message: 'Informe um horário válido no formato HH:mm.',
      );
    }
  }

  /// Valida lista de substituição completa.
  static void validateReplacementItems(List<BoardItem> items) {
    if (items.isEmpty) {
      throw const AppFailure(
        code: 'backup.empty_items',
        message: 'O backup não contém itens.',
      );
    }

    final ids = <int>{};

    for (final item in items) {
      if (item.id <= 0 || !ids.add(item.id)) {
        throw const AppFailure(
          code: 'backup.invalid_id',
          message: 'O backup contém ids inválidos ou duplicados.',
        );
      }

      if (item.label.trim().isEmpty) {
        throw const AppFailure(
          code: 'backup.invalid_label',
          message: 'O backup contém item sem nome.',
        );
      }
    }

    for (final item in items) {
      if (item.parentId == 0) {
        continue;
      }

      final parent = items.where((candidate) => candidate.id == item.parentId);

      if (parent.isEmpty || !parent.first.isFolder) {
        throw const AppFailure(
          code: 'backup.invalid_parent',
          message: 'O backup contém hierarquia inválida.',
        );
      }
    }
  }

  /// Resolve alarme apenas para cards.
  static String? resolveAlarmTime(BoardItemDraft draft) {
    if (draft.type != BoardItemType.card) {
      return null;
    }

    return AlarmTime.tryParse(draft.alarmTime)?.formatted;
  }

  /// Normaliza labels customizados removendo entradas vazias.
  static Map<String, String> normalizeCustomLabels(Map<String, String> labels) {
    final normalized = <String, String>{};

    for (final entry in labels.entries) {
      final value = entry.value.trim();
      if (value.isNotEmpty) {
        normalized[entry.key] = value;
      }
    }

    return normalized;
  }

  /// Converte string opcional em nulo quando vazia.
  static String? trimToNull(String? value) {
    final trimmed = value?.trim();

    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }

    return trimmed;
  }
}
