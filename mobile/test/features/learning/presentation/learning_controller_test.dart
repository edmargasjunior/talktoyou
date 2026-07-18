/**
 * @file learning_controller_test.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description testes do controller do módulo Aprender
 * @motivation Garantir fluxo CONFIG → PLAYING → SUCCESS e persistência do toggle.
 */

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_you_mobile/core/storage/in_memory_preferences_repository.dart';
import 'package:talk_to_you_mobile/features/learning/domain/entities/learning_phase.dart';
import 'package:talk_to_you_mobile/features/learning/presentation/providers/learning_providers.dart';
import 'package:talk_to_you_mobile/features/settings/presentation/providers/settings_providers.dart';

void main() {
  ProviderContainer makeContainer(InMemoryPreferencesRepository prefs) {
    final container = ProviderContainer(
      overrides: [preferencesRepositoryProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('carrega e persiste módulo ativado', () async {
    final prefs = InMemoryPreferencesRepository();
    final container = makeContainer(prefs);

    await container.read(learningControllerProvider.future);
    await container.read(learningControllerProvider.notifier).setEnabled(true);

    expect(await prefs.readBool(LearningKeys.enabled), isTrue);
    expect(container.read(learningControllerProvider).value?.enabled, isTrue);
  });

  test('inicia desafio e completa sequência com sucesso', () async {
    final prefs = InMemoryPreferencesRepository();
    final container = makeContainer(prefs);
    final controller = container.read(learningControllerProvider.notifier);

    await container.read(learningControllerProvider.future);
    await controller.setEnabled(true);
    await controller.selectFolder(1);
    await controller.startGame();

    final playing = container.read(learningControllerProvider).value!;
    expect(playing.phase, LearningPhase.playing);
    expect(playing.challenge, isNotNull);
    expect(playing.challenge!.correctSequenceIds.first, 1);
    expect(playing.challenge!.correctSequenceIds, hasLength(2));

    for (final item in playing.challenge!.correctSequence) {
      await controller.tapCard(item);
    }

    final success = container.read(learningControllerProvider).value!;
    expect(success.phase, LearningPhase.success);
    expect(success.message, 'Muito bem!');
  });

  test('erro reinicia sequência do usuário', () async {
    final prefs = InMemoryPreferencesRepository();
    final container = makeContainer(prefs);
    final controller = container.read(learningControllerProvider.notifier);

    await container.read(learningControllerProvider.future);
    await controller.setEnabled(true);
    await controller.selectFolder(1);
    await controller.startGame();

    final playing = container.read(learningControllerProvider).value!;
    final wrong = playing.challenge!.boardCards.firstWhere(
      (item) => item.id != playing.challenge!.correctSequenceIds.first,
    );

    final result = await controller.tapCard(wrong);

    expect(result, LearningTapResult.error);
    expect(
      container.read(learningControllerProvider).value?.userSequence,
      isEmpty,
    );
    expect(
      container.read(learningControllerProvider).value?.message,
      'Vamos tentar de novo.',
    );
  });
}
