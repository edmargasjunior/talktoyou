/**
 * @file build_learning_challenge.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description caso de uso para montar desafio do módulo Aprender
 * @motivation Replicar as regras do PWA: alvo sorteado, composição e distratores.
 */

import 'dart:math';

import '../../../../shared/domain/value_objects/language_code.dart';
import '../../../board/domain/entities/board_item.dart';
import '../../../board/domain/usecases/resolve_item_label.dart';
import '../entities/learning_challenge.dart';

/// Quantidade padrão de distratores herdada do PWA.
const kLearningDistractorCount = 3;

/// Monta um desafio do módulo Aprender.
class BuildLearningChallenge {
  /// Cria o caso de uso.
  BuildLearningChallenge({ResolveItemLabel? resolveItemLabel, Random? random})
    : _resolveItemLabel = resolveItemLabel ?? ResolveItemLabel(),
      _random = random ?? Random();

  final ResolveItemLabel _resolveItemLabel;
  final Random _random;

  /// Retorna um desafio para [parentFolder] usando seus filhos e distratores.
  LearningChallenge call({
    required BoardItem parentFolder,
    required List<BoardItem> childCards,
    required List<BoardItem> allItems,
    required LanguageCode language,
  }) {
    final eligibleChildren = childCards
        .where((item) => !item.isFolder)
        .toList(growable: false);

    if (!parentFolder.isFolder) {
      throw ArgumentError.value(
        parentFolder.id,
        'parentFolder',
        'Item não é pasta.',
      );
    }

    if (eligibleChildren.isEmpty) {
      throw StateError('A pasta selecionada não tem cards.');
    }

    final target = eligibleChildren[_random.nextInt(eligibleChildren.length)];
    final correctSequence = parentFolder.composeMode
        ? [parentFolder, target]
        : [target];
    final excludedIds = {
      target.id,
      if (parentFolder.composeMode) parentFolder.id,
    };

    final distractors = allItems
        .where(
          (item) =>
              !item.isFolder &&
              item.parentId != parentFolder.id &&
              !excludedIds.contains(item.id),
        )
        .take(kLearningDistractorCount)
        .toList();

    final boardCards = <BoardItem>[
      if (parentFolder.composeMode) parentFolder,
      target,
      ...distractors,
    ]..shuffle(_random);

    return LearningChallenge(
      parentFolder: parentFolder,
      targetChild: target,
      correctSequence: correctSequence,
      boardCards: boardCards,
      instruction: _buildInstruction(parentFolder, target, language),
    );
  }

  String _buildInstruction(
    BoardItem parentFolder,
    BoardItem target,
    LanguageCode language,
  ) {
    final childLabel = _resolveItemLabel(target, language: language);

    if (!parentFolder.composeMode) {
      return 'Monte a frase: $childLabel';
    }

    final parentLabel = _resolveItemLabel(parentFolder, language: language);
    return 'Monte a frase: $parentLabel + $childLabel';
  }
}
