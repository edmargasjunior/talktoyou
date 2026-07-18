/**
 * @file board_speech_controller_test.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description testes do controller de fala da prancha
 * @motivation Validar composição, acionamento do TTS e debounce anti-toque de forma determinística.
 */

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_you_mobile/core/platform/in_memory_speech_service.dart';
import 'package:talk_to_you_mobile/core/platform/media_services.dart';
import 'package:talk_to_you_mobile/core/storage/in_memory_preferences_repository.dart';
import 'package:talk_to_you_mobile/core/utils/clock.dart';
import 'package:talk_to_you_mobile/features/board/domain/entities/board_item.dart';
import 'package:talk_to_you_mobile/features/board/presentation/providers/media_providers.dart';
import 'package:talk_to_you_mobile/features/board/presentation/providers/speech_providers.dart';
import 'package:talk_to_you_mobile/features/settings/presentation/providers/settings_providers.dart';

void main() {
  const composeFolder = BoardItem(
    id: 1,
    parentId: 0,
    type: BoardItemType.folder,
    label: 'Eu Quero',
    composeMode: true,
  );

  const simpleFolder = BoardItem(
    id: 3,
    parentId: 0,
    type: BoardItemType.folder,
    label: 'Comunicação',
  );

  const water = BoardItem(
    id: 2,
    parentId: 1,
    type: BoardItemType.card,
    label: 'Água',
  );

  const yes = BoardItem(
    id: 4,
    parentId: 3,
    type: BoardItemType.card,
    label: 'Sim',
  );

  const audioCard = BoardItem(
    id: 5,
    parentId: 3,
    type: BoardItemType.card,
    label: 'Minha voz',
    audioPath: 'local://minha-voz.m4a',
  );

  test('compõe pasta + card e aciona o serviço de fala', () async {
    final speech = InMemorySpeechService();
    final container = ProviderContainer(
      overrides: [speechServiceProvider.overrideWithValue(speech)],
    );
    addTearDown(container.dispose);

    final controller = container.read(boardSpeechControllerProvider.notifier);
    final phrase = await controller.speakItem(
      parent: composeFolder,
      item: water,
    );

    expect(phrase, 'Eu Quero Água');
    expect(speech.lastSpokenText, 'Eu Quero Água');
    expect(speech.lastLanguageCode, 'pt-BR');
    expect(
      container.read(boardSpeechControllerProvider).phrase,
      'Eu Quero Água',
    );
    expect(container.read(boardSpeechControllerProvider).isSpeaking, isFalse);
  });

  test('fala apenas o card quando a pasta não compõe', () async {
    final speech = InMemorySpeechService();
    final container = ProviderContainer(
      overrides: [speechServiceProvider.overrideWithValue(speech)],
    );
    addTearDown(container.dispose);

    final controller = container.read(boardSpeechControllerProvider.notifier);
    final phrase = await controller.speakItem(parent: simpleFolder, item: yes);

    expect(phrase, 'Sim');
    expect(speech.lastSpokenText, 'Sim');
  });

  test('debounce ignora toques repetidos dentro da janela', () async {
    var now = DateTime(2026, 7, 3, 8);
    final speech = InMemorySpeechService();
    final container = ProviderContainer(
      overrides: [
        speechServiceProvider.overrideWithValue(speech),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(container.dispose);

    final controller = container.read(boardSpeechControllerProvider.notifier);

    final first = await controller.speakItem(item: yes, debounceEnabled: true);
    expect(first, 'Sim');

    now = now.add(const Duration(milliseconds: 500));
    final second = await controller.speakItem(item: yes, debounceEnabled: true);
    expect(second, '');
    expect(speech.spokenCount, 1);

    now = now.add(const Duration(milliseconds: 1300));
    final third = await controller.speakItem(item: yes, debounceEnabled: true);
    expect(third, 'Sim');
    expect(speech.spokenCount, 2);
  });

  test('sem debounce fala em toques consecutivos', () async {
    final speech = InMemorySpeechService();
    final container = ProviderContainer(
      overrides: [speechServiceProvider.overrideWithValue(speech)],
    );
    addTearDown(container.dispose);

    final controller = container.read(boardSpeechControllerProvider.notifier);
    await controller.speakItem(item: yes);
    await controller.speakItem(item: yes);

    expect(speech.spokenCount, 2);
  });

  test('áudio personalizado substitui TTS', () async {
    final speech = InMemorySpeechService();
    final audio = InMemoryCustomAudioService();
    final container = ProviderContainer(
      overrides: [
        speechServiceProvider.overrideWithValue(speech),
        customAudioServiceProvider.overrideWithValue(audio),
      ],
    );
    addTearDown(container.dispose);

    final controller = container.read(boardSpeechControllerProvider.notifier);
    final phrase = await controller.speakItem(item: audioCard);

    expect(phrase, 'Minha voz');
    expect(speech.spokenCount, 0);
    expect(audio.lastPlayedAudioPath, 'local://minha-voz.m4a');
    expect(audio.playedCount, 1);
  });

  test('aplica preferências de voz persistidas ao TTS', () async {
    final speech = InMemorySpeechService();
    final prefs = InMemoryPreferencesRepository(
      initialValues: {
        SettingsKeys.voice: 'Luciana',
        SettingsKeys.speechRate: '1.4',
        SettingsKeys.speechPitch: '0.8',
      },
    );
    final container = ProviderContainer(
      overrides: [
        speechServiceProvider.overrideWithValue(speech),
        preferencesRepositoryProvider.overrideWithValue(prefs),
      ],
    );
    addTearDown(container.dispose);

    // Garante que as preferências foram carregadas antes da fala.
    await container.read(settingsControllerProvider.future);

    final controller = container.read(boardSpeechControllerProvider.notifier);
    await controller.speakItem(item: yes);

    expect(speech.lastVoiceName, 'Luciana');
    expect(speech.lastRate, 1.4);
    expect(speech.lastPitch, 0.8);
  });
}
