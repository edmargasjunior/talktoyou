/**
 * @file build_speech_sequence.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description caso de uso para montar sequência de fala
 * @motivation Preservar a regra de negócio `composeMode` do PWA em domínio puro e testável.
 */

import '../entities/board_item.dart';

/// Monta a sequência semântica que deverá ser falada ao tocar em um card.
class BuildSpeechSequence {
  /// Retorna pasta + card quando a pasta compõe frase; caso contrário, só card.
  List<BoardItem> call({BoardItem? parent, required BoardItem item}) {
    if (parent != null && parent.composeMode) {
      return [parent, item];
    }

    return [item];
  }
}
