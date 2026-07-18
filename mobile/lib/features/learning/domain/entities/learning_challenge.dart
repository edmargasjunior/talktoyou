/**
 * @file learning_challenge.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description desafio do módulo Aprender
 * @motivation Representar alvo, sequência correta e tabuleiro de distratores de forma testável.
 */

import '../../../board/domain/entities/board_item.dart';

/// Desafio ativo do módulo Aprender.
class LearningChallenge {
  /// Cria um desafio.
  const LearningChallenge({
    required this.parentFolder,
    required this.targetChild,
    required this.correctSequence,
    required this.boardCards,
    required this.instruction,
  });

  /// Pasta escolhida.
  final BoardItem parentFolder;

  /// Card filho objetivo.
  final BoardItem targetChild;

  /// Sequência correta (pasta + filho quando composeMode está ativo).
  final List<BoardItem> correctSequence;

  /// Cards exibidos no tabuleiro (correto + distratores + pasta quando necessário).
  final List<BoardItem> boardCards;

  /// Instrução textual do desafio.
  final String instruction;

  /// Ids da sequência correta.
  List<int> get correctSequenceIds =>
      correctSequence.map((item) => item.id).toList(growable: false);

  /// Indica se o desafio usa composição pasta + card.
  bool get usesCompose => parentFolder.composeMode;
}
