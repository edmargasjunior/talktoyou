/**
 * @file build_spoken_phrase.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description caso de uso para montar a frase falada a partir da sequência
 * @motivation Consolidar a composição de frase (pasta + card) do PWA em domínio puro e testável.
 */

import '../../../../shared/domain/value_objects/language_code.dart';
import '../entities/board_item.dart';
import 'resolve_spoken_label.dart';

/// Monta a frase falada juntando os rótulos da sequência informada.
class BuildSpokenPhrase {
  /// Cria o caso de uso com um resolvedor de rótulos opcional (para testes).
  BuildSpokenPhrase({ResolveSpokenLabel? resolveSpokenLabel})
    : _resolveSpokenLabel = resolveSpokenLabel ?? ResolveSpokenLabel();

  final ResolveSpokenLabel _resolveSpokenLabel;

  /// Retorna a frase final, sem espaços duplicados ou bordas em branco.
  String call(
    List<BoardItem> sequence, {
    LanguageCode language = LanguageCode.ptBr,
  }) {
    final phrase = sequence
        .map((item) => _resolveSpokenLabel(item, language: language))
        .where((label) => label.isNotEmpty)
        .join(' ')
        .trim();

    return phrase.replaceAll(RegExp(r'\s+'), ' ');
  }
}
