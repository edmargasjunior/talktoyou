/**
 * @file settings_controller_test.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description testes do controller de preferências do usuário
 * @motivation Garantir carregamento e persistência de grade e debounce, substituindo o localStorage do PWA.
 */

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_you_mobile/core/storage/in_memory_preferences_repository.dart';
import 'package:talk_to_you_mobile/features/settings/domain/entities/board_grid_size.dart';
import 'package:talk_to_you_mobile/features/settings/presentation/providers/settings_providers.dart';
import 'package:talk_to_you_mobile/shared/domain/value_objects/language_code.dart';

void main() {
  test('carrega padrões quando não há preferências salvas', () async {
    final container = ProviderContainer(
      overrides: [
        preferencesRepositoryProvider.overrideWithValue(
          InMemoryPreferencesRepository(),
        ),
      ],
    );
    addTearDown(container.dispose);

    final settings = await container.read(settingsControllerProvider.future);

    expect(settings.gridSize, BoardGridSize.auto);
    expect(settings.debounceEnabled, isFalse);
    expect(settings.language, LanguageCode.ptBr);
  });

  test('carrega preferências previamente persistidas', () async {
    final prefs = InMemoryPreferencesRepository(
      initialValues: {SettingsKeys.gridSize: '3', SettingsKeys.debounce: true},
    );
    final container = ProviderContainer(
      overrides: [preferencesRepositoryProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);

    final settings = await container.read(settingsControllerProvider.future);

    expect(settings.gridSize, BoardGridSize.three);
    expect(settings.debounceEnabled, isTrue);
  });

  test('persiste alterações de grade e debounce', () async {
    final prefs = InMemoryPreferencesRepository();
    final container = ProviderContainer(
      overrides: [preferencesRepositoryProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);

    await container.read(settingsControllerProvider.future);
    final controller = container.read(settingsControllerProvider.notifier);

    await controller.setGridSize(BoardGridSize.four);
    await controller.setDebounceEnabled(true);

    expect(await prefs.readString(SettingsKeys.gridSize), '4');
    expect(await prefs.readBool(SettingsKeys.debounce), isTrue);

    final state = container.read(settingsControllerProvider).value;
    expect(state?.gridSize, BoardGridSize.four);
    expect(state?.debounceEnabled, isTrue);
  });

  test('carrega preferências de voz persistidas', () async {
    final prefs = InMemoryPreferencesRepository(
      initialValues: {
        SettingsKeys.voice: 'Luciana',
        SettingsKeys.speechRate: '1.5',
        SettingsKeys.speechPitch: '0.9',
      },
    );
    final container = ProviderContainer(
      overrides: [preferencesRepositoryProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);

    final settings = await container.read(settingsControllerProvider.future);

    expect(settings.voiceName, 'Luciana');
    expect(settings.speechRate, 1.5);
    expect(settings.speechPitch, 0.9);
  });

  test('persiste e limpa voz preferida', () async {
    final prefs = InMemoryPreferencesRepository();
    final container = ProviderContainer(
      overrides: [preferencesRepositoryProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);

    await container.read(settingsControllerProvider.future);
    final controller = container.read(settingsControllerProvider.notifier);

    await controller.setVoiceName('Ricardo');
    await controller.setSpeechRate(1.3);
    await controller.setSpeechPitch(1.2);

    expect(await prefs.readString(SettingsKeys.voice), 'Ricardo');
    expect(await prefs.readString(SettingsKeys.speechRate), '1.3');
    expect(await prefs.readString(SettingsKeys.speechPitch), '1.2');

    await controller.setVoiceName('   ');
    expect(await prefs.readString(SettingsKeys.voice), isNull);
    expect(container.read(settingsControllerProvider).value?.voiceName, isNull);
  });

  test('persiste idioma do aplicativo', () async {
    final prefs = InMemoryPreferencesRepository();
    final container = ProviderContainer(
      overrides: [preferencesRepositoryProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);

    await container.read(settingsControllerProvider.future);
    final controller = container.read(settingsControllerProvider.notifier);

    await controller.setLanguage(LanguageCode.enUs);

    expect(await prefs.readString(SettingsKeys.language), 'en-US');
    expect(
      container.read(settingsControllerProvider).value?.language,
      LanguageCode.enUs,
    );
  });
}
