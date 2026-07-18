/**
 * @file board_providers.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description providers da feature de prancha
 * @motivation Concentrar injeção de dependência e estado de leitura da prancha em uma camada substituível por persistência real.
 */

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/platform/in_memory_alarm_scheduler.dart';
import '../../../../core/platform/platform_services.dart';
import '../../data/repositories/seed_board_repository.dart';
import '../../domain/entities/board_item.dart';
import '../../domain/entities/board_item_draft.dart';
import '../../domain/repositories/board_repository.dart';

/// Provider do repositório atual da prancha.
///
/// Sprint 2 usa seed em memória. A implementação persistente substituirá este
/// provider sem alterar a UI.
final boardRepositoryProvider = Provider<BoardRepository>((ref) {
  return SeedBoardRepository();
});

/// Revisão em memória da prancha, incrementada após mutações de CRUD.
final boardRevisionProvider = NotifierProvider<BoardRevision, int>(
  BoardRevision.new,
);

/// Estado simples de revisão para invalidar leituras após mutações.
class BoardRevision extends Notifier<int> {
  @override
  int build() => 0;

  /// Incrementa a revisão da prancha.
  void bump() => state++;
}

/// Provider parametrizado para filhos diretos de uma pasta.
final boardChildrenProvider = FutureProvider.family<List<BoardItem>, int>((
  ref,
  parentId,
) {
  ref.watch(boardRevisionProvider);
  return ref.watch(boardRepositoryProvider).getChildren(parentId);
});

/// Provider com a lista completa de itens para telas de gerenciamento.
final boardItemsProvider = FutureProvider<List<BoardItem>>((ref) {
  ref.watch(boardRevisionProvider);
  return ref.watch(boardRepositoryProvider).getAll();
});

/// Provider do agendador de alarmes atual.
///
/// Implementação substituível enquanto o agendamento nativo (notificações
/// locais/alarm manager) aguarda desbloqueio de plugins.
final alarmSchedulerProvider = Provider<AlarmScheduler>((ref) {
  return InMemoryAlarmScheduler();
});

/// Controller de operações estruturais da prancha.
final boardCrudControllerProvider = Provider<BoardCrudController>((ref) {
  return BoardCrudController(ref);
});

/// Orquestra mutações do repositório e atualiza os providers dependentes.
class BoardCrudController {
  /// Cria o controller.
  const BoardCrudController(this._ref);

  final Ref _ref;

  BoardRepository get _repository => _ref.read(boardRepositoryProvider);

  AlarmScheduler get _alarmScheduler => _ref.read(alarmSchedulerProvider);

  /// Cria um item.
  Future<BoardItem> create(BoardItemDraft draft) async {
    final item = await _repository.create(draft);
    await _syncAlarm(item);
    _bumpRevision();
    return item;
  }

  /// Atualiza um item.
  Future<BoardItem> update(int id, BoardItemDraft draft) async {
    final item = await _repository.update(id, draft);
    await _syncAlarm(item);
    _bumpRevision();
    return item;
  }

  /// Exclui um item e seus descendentes.
  Future<void> deleteRecursive(int id) async {
    await _repository.deleteRecursive(id);
    await _alarmScheduler.cancel(id);
    _bumpRevision();
  }

  /// Sincroniza o agendamento do alarme conforme o item salvo.
  Future<void> _syncAlarm(BoardItem item) async {
    final alarm = item.alarmTime?.trim();

    if (alarm != null && alarm.isNotEmpty) {
      await _alarmScheduler.schedule(
        itemId: item.id,
        time: alarm,
        label: item.label,
      );
    } else {
      await _alarmScheduler.cancel(item.id);
    }
  }

  void _bumpRevision() {
    _ref.read(boardRevisionProvider.notifier).bump();
  }
}
