/**
 * @file board_alarm_controller_test.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description testes do agendamento de alarmes via controller de CRUD
 * @motivation Validar que criar/editar/excluir sincroniza corretamente o agendador substituível.
 */

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_you_mobile/core/platform/in_memory_alarm_scheduler.dart';
import 'package:talk_to_you_mobile/features/board/domain/entities/board_item.dart';
import 'package:talk_to_you_mobile/features/board/domain/entities/board_item_draft.dart';
import 'package:talk_to_you_mobile/features/board/presentation/providers/board_providers.dart';

void main() {
  ProviderContainer makeContainer(InMemoryAlarmScheduler scheduler) {
    final container = ProviderContainer(
      overrides: [alarmSchedulerProvider.overrideWithValue(scheduler)],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('agenda alarme ao criar card com horário válido', () async {
    final scheduler = InMemoryAlarmScheduler();
    final container = makeContainer(scheduler);

    final created = await container
        .read(boardCrudControllerProvider)
        .create(
          const BoardItemDraft(
            parentId: 1,
            type: BoardItemType.card,
            label: 'Remédio',
            alarmTime: '07:30',
          ),
        );

    expect(scheduler.scheduled[created.id]?.time, '07:30');
    expect(scheduler.scheduled[created.id]?.label, 'Remédio');
  });

  test('cancela alarme ao atualizar removendo o horário', () async {
    final scheduler = InMemoryAlarmScheduler();
    final container = makeContainer(scheduler);
    final controller = container.read(boardCrudControllerProvider);

    final created = await controller.create(
      const BoardItemDraft(
        parentId: 1,
        type: BoardItemType.card,
        label: 'Remédio',
        alarmTime: '07:30',
      ),
    );

    await controller.update(
      created.id,
      const BoardItemDraft(
        parentId: 1,
        type: BoardItemType.card,
        label: 'Remédio',
      ),
    );

    expect(scheduler.scheduled.containsKey(created.id), isFalse);
  });

  test('cancela alarme ao excluir o item', () async {
    final scheduler = InMemoryAlarmScheduler();
    final container = makeContainer(scheduler);
    final controller = container.read(boardCrudControllerProvider);

    final created = await controller.create(
      const BoardItemDraft(
        parentId: 1,
        type: BoardItemType.card,
        label: 'Remédio',
        alarmTime: '07:30',
      ),
    );

    await controller.deleteRecursive(created.id);

    expect(scheduler.scheduled.containsKey(created.id), isFalse);
  });
}
