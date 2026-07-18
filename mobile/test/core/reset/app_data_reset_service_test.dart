/**
 * @file app_data_reset_service_test.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description testes do reset total de dados
 * @motivation Garantir eliminação de prancha, preferências e mídia local.
 */

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_you_mobile/core/logging/noop_app_logger.dart';
import 'package:talk_to_you_mobile/core/platform/in_memory_alarm_scheduler.dart';
import 'package:talk_to_you_mobile/core/reset/app_data_reset_service.dart';
import 'package:talk_to_you_mobile/core/storage/in_memory_preferences_repository.dart';
import 'package:talk_to_you_mobile/features/board/data/repositories/seed_board_repository.dart';
import 'package:talk_to_you_mobile/features/board/domain/entities/board_item_draft.dart';
import 'package:talk_to_you_mobile/features/board/domain/entities/board_item.dart';
import 'package:talk_to_you_mobile/features/learning/presentation/providers/learning_providers.dart';
import 'package:talk_to_you_mobile/features/settings/presentation/providers/settings_providers.dart';

import '../../support/fake_app_media_storage.dart';

void main() {
  test('resetTotal limpa prancha, preferências e mídia', () async {
    final repository = SeedBoardRepository();
    final preferences = InMemoryPreferencesRepository(
      initialValues: {
        SettingsKeys.language: 'en-US',
        LearningKeys.enabled: true,
      },
    );
    final mediaStorage = FakeAppMediaStorage();
    final alarmScheduler = InMemoryAlarmScheduler();

    await repository.create(
      const BoardItemDraft(
        parentId: 0,
        type: BoardItemType.card,
        label: 'Card temporário',
        alarmTime: '08:00',
      ),
    );

    final mediaDir = await mediaStorage.userMediaDirectory();
    final mediaFile = File('${mediaDir.path}/audio.m4a');
    await mediaFile.create(recursive: true);
    await mediaFile.writeAsString('audio');

    final service = AppDataResetService(
      boardRepository: repository,
      preferencesRepository: preferences,
      mediaStorage: mediaStorage,
      alarmScheduler: alarmScheduler,
      logger: NoopAppLogger(),
    );

    await service.resetTotal();

    final all = await repository.getAll();
    final language = await preferences.readString(SettingsKeys.language);
    final learningEnabled = await preferences.readBool(LearningKeys.enabled);

    expect(all.every((item) => item.isSystem), isTrue);
    expect(language, isNull);
    expect(learningEnabled, isNull);
    expect(await mediaFile.exists(), isFalse);
    expect(alarmScheduler.scheduled, isEmpty);
  });
}
