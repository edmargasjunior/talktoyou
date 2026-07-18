/**
 * @file board_screen.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description tela principal da prancha CAA
 * @motivation Entregar navegação, comunicação por voz, grade configurável e acessibilidade sobre a pré-carga oficial.
 */

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../i18n/domain/entities/app_strings.dart';
import '../../i18n/presentation/providers/i18n_providers.dart';
import '../../settings/domain/entities/app_settings.dart';
import '../../settings/domain/entities/board_grid_size.dart';
import '../../settings/presentation/providers/settings_providers.dart';
import '../../../shared/domain/value_objects/language_code.dart';
import '../domain/entities/board_item.dart';
import '../domain/usecases/resolve_item_label.dart';
import 'providers/board_providers.dart';
import 'providers/phone_providers.dart';
import 'providers/speech_providers.dart';
import 'widgets/board_item_tile.dart';

/// Tela de prancha navegável com comunicação por voz.
class BoardScreen extends ConsumerStatefulWidget {
  /// Cria a tela de prancha.
  const BoardScreen({super.key});

  @override
  ConsumerState<BoardScreen> createState() => _BoardScreenState();
}

class _BoardScreenState extends ConsumerState<BoardScreen> {
  final List<BoardItem> _path = [];
  int _currentParentId = 0;

  String _labelFor(
    BoardItem item,
    ResolveItemLabel resolve,
    LanguageCode lang,
  ) {
    return resolve(item, language: lang);
  }

  @override
  Widget build(BuildContext context) {
    final children = ref.watch(boardChildrenProvider(_currentParentId));
    final settings =
        ref.watch(settingsControllerProvider).value ?? const AppSettings();
    final speech = ref.watch(boardSpeechControllerProvider);
    final strings = ref.watch(appStringsProvider);
    final resolve = ref.watch(resolveItemLabelProvider);
    final language = settings.language;

    final canGoBack = _path.isNotEmpty;
    final title = canGoBack
        ? _labelFor(_path.last, resolve, language)
        : strings.boardHome;

    return PopScope(
      canPop: !canGoBack,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && canGoBack) {
          _goBack();
        }
      },
      child: Scaffold(
      appBar: AppBar(
        leading: canGoBack
            ? IconButton(
                tooltip: strings.boardBack,
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: _goBack,
              )
            : null,
        title: Text(title),
        actions: [
          IconButton(
            tooltip: strings.boardManageItems,
            icon: const Icon(Icons.edit_note_rounded),
            onPressed: () => context.push('/manage'),
          ),
          IconButton(
            tooltip: strings.boardSettings,
            icon: const Icon(Icons.settings_rounded),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _SentenceBar(
              phrase: speech.phrase,
              isSpeaking: speech.isSpeaking,
              hint: strings.boardPhraseHint,
            ),
            Expanded(
              child: children.when(
                data: (items) => _BoardGrid(
                  items: items,
                  gridSize: settings.gridSize,
                  language: language,
                  onItemTap: _handleItemTap,
                ),
                error: (error, stackTrace) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      strings.manageLoadError,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                ),
                loading: () => const Center(child: CircularProgressIndicator()),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Future<void> _handleItemTap(BoardItem item) async {
    final settings =
        ref.read(settingsControllerProvider).value ?? const AppSettings();
    final resolve = ref.read(resolveItemLabelProvider);
    final strings = ref.read(appStringsProvider);

    if (item.isFolder) {
      setState(() {
        _path.add(item);
        _currentParentId = item.id;
      });
      return;
    }

    final parent = _path.isEmpty ? null : _path.last;

    final spoken = await ref
        .read(boardSpeechControllerProvider.notifier)
        .speakItem(
          parent: parent,
          item: item,
          debounceEnabled: settings.debounceEnabled,
          language: settings.language,
        );

    if (item.isEmergencyPhone && spoken.isNotEmpty) {
      await _handleEmergencyDial(item, resolve, settings.language, strings);
    }
  }

  Future<void> _handleEmergencyDial(
    BoardItem item,
    ResolveItemLabel resolve,
    LanguageCode language,
    AppStrings strings,
  ) async {
    final attempt = await ref.read(phoneDialControllerProvider).dial(item);

    if (!mounted || attempt != DialAttempt.missingNumber) {
      return;
    }

    final label = resolve(item, language: language);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(strings.emergencyMissingPhone(label))),
    );
  }

  void _goBack() {
    setState(() {
      _path.removeLast();
      _currentParentId = _path.isEmpty ? 0 : _path.last.id;
    });
  }
}

/// Barra superior que exibe e anuncia a frase falada (região viva).
class _SentenceBar extends StatelessWidget {
  const _SentenceBar({
    required this.phrase,
    required this.isSpeaking,
    required this.hint,
  });

  final String phrase;
  final bool isSpeaking;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasPhrase = phrase.isNotEmpty;

    return Container(
      width: double.infinity,
      color: colorScheme.surfaceContainerHighest,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(
            isSpeaking
                ? Icons.volume_up_rounded
                : Icons.chat_bubble_outline_rounded,
            color: colorScheme.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Semantics(
              liveRegion: true,
              label: hasPhrase ? phrase : hint,
              child: Text(
                hasPhrase ? phrase : hint,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: hasPhrase ? FontWeight.bold : FontWeight.normal,
                  color: hasPhrase
                      ? colorScheme.onSurface
                      : colorScheme.onSurfaceVariant,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BoardGrid extends ConsumerWidget {
  const _BoardGrid({
    required this.items,
    required this.gridSize,
    required this.language,
    required this.onItemTap,
  });

  final List<BoardItem> items;
  final BoardGridSize gridSize;
  final LanguageCode language;
  final ValueChanged<BoardItem> onItemTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final resolve = ref.watch(resolveItemLabelProvider);

    if (items.isEmpty) {
      return Center(child: Text(strings.boardEmpty));
    }

    final columns = gridSize.columns;
    final gridDelegate = columns == null
        ? const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 180,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.82,
          )
        : SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.82,
          );

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: gridDelegate,
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final displayLabel = resolve(item, language: language);

        return BoardItemTile(
          item: item,
          displayLabel: displayLabel,
          openFolderHint: strings.boardOpenFolder,
          selectCardHint: strings.boardSelectCard,
          customImageLabel: strings.boardCustomImage,
          onTap: () => onItemTap(item),
        );
      },
    );
  }
}
