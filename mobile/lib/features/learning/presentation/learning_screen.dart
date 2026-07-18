/**
 * @file learning_screen.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description tela nativa do módulo Aprender
 * @motivation Recriar o fluxo de aprendizagem do PWA em experiência Flutter acessível.
 */

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../board/domain/entities/board_item.dart';
import '../../board/domain/usecases/resolve_item_label.dart';
import '../../board/presentation/providers/board_providers.dart';
import '../../i18n/presentation/providers/i18n_providers.dart';
import '../../settings/domain/entities/app_settings.dart';
import '../../settings/presentation/providers/settings_providers.dart';
import '../domain/entities/learning_phase.dart';
import 'providers/learning_providers.dart';

/// Tela do módulo Aprender.
class LearningScreen extends ConsumerWidget {
  /// Cria a tela.
  const LearningScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final learning = ref.watch(learningControllerProvider);
    final folders = ref.watch(boardItemsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Aprender')),
      body: SafeArea(
        child: learning.when(
          data: (state) => folders.when(
            data: (items) => _LearningContent(
              state: state,
              folders: items.where((item) => item.isFolder).toList(),
            ),
            error: (error, stackTrace) =>
                const Center(child: Text('Erro ao carregar categorias.')),
            loading: () => const Center(child: CircularProgressIndicator()),
          ),
          error: (error, stackTrace) =>
              const Center(child: Text('Erro ao carregar Aprender.')),
          loading: () => const Center(child: CircularProgressIndicator()),
        ),
      ),
    );
  }
}

class _LearningContent extends ConsumerWidget {
  const _LearningContent({required this.state, required this.folders});

  final LearningState state;
  final List<BoardItem> folders;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(learningControllerProvider.notifier);
    final language =
        ref.watch(settingsControllerProvider).value?.language ??
        const AppSettings().language;
    final resolve = ref.watch(resolveItemLabelProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: state.enabled,
          onChanged: controller.setEnabled,
          title: const Text('Ativar Aprender'),
          subtitle: const Text(
            'Habilita atividades simples usando os próprios cards da prancha.',
          ),
        ),
        const Divider(height: 32),
        Text(
          'Categoria da prancha',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<int>(
          initialValue: state.selectedFolderId,
          decoration: const InputDecoration(labelText: 'Escolha uma pasta'),
          items: [
            for (final folder in folders)
              DropdownMenuItem(
                value: folder.id,
                child: Text(resolve(folder, language: language)),
              ),
          ],
          onChanged: state.enabled ? controller.selectFolder : null,
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: state.enabled && !state.busy ? controller.startGame : null,
          icon: const Icon(Icons.play_arrow_rounded),
          label: const Text('Iniciar jogo'),
        ),
        const SizedBox(height: 24),
        if (state.message.isNotEmpty)
          _LearningMessage(phase: state.phase, message: state.message),
        if (state.phase == LearningPhase.playing && state.challenge != null)
          _LearningBoard(
            cards: state.challenge!.boardCards,
            expectedProgress: state.userSequence.length,
          ),
        if (state.phase == LearningPhase.success) ...[
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: controller.resetGame,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Novo desafio'),
          ),
        ],
      ],
    );
  }
}

class _LearningMessage extends StatelessWidget {
  const _LearningMessage({required this.phase, required this.message});

  final LearningPhase phase;
  final String message;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final color = switch (phase) {
      LearningPhase.success => colorScheme.primaryContainer,
      LearningPhase.playing => colorScheme.surfaceContainerHighest,
      LearningPhase.config => colorScheme.surfaceContainerHighest,
    };

    return Semantics(
      liveRegion: true,
      child: Card(
        color: color,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            message,
            style: Theme.of(context).textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}

class _LearningBoard extends ConsumerWidget {
  const _LearningBoard({required this.cards, required this.expectedProgress});

  final List<BoardItem> cards;
  final int expectedProgress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(learningControllerProvider.notifier);
    final language =
        ref.watch(settingsControllerProvider).value?.language ??
        const AppSettings().language;
    final resolve = ResolveItemLabel();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        Text(
          'Toque na sequência correta. Progresso: $expectedProgress',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final card in cards)
              SizedBox(
                width: 150,
                child: FilledButton.tonal(
                  onPressed: () => controller.tapCard(card),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      resolve(card, language: language).toUpperCase(),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
