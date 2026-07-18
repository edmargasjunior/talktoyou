/**
 * @file resolve_spoken_label.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description caso de uso para resolver o rótulo falado de um item
 * @motivation Preservar a regra do PWA em que a fala usa o mesmo rótulo exibido, respeitando personalização e tradução oficial.
 */

import '../../../../shared/domain/value_objects/language_code.dart';
import '../entities/board_item.dart';
import 'resolve_item_label.dart';

/// Resolve o texto que deve ser falado para um item.
///
/// Delega para [ResolveItemLabel], garantindo paridade entre exibição e fala.
class ResolveSpokenLabel {
  /// Cria o caso de uso com resolvedor opcional (para testes).
  ResolveSpokenLabel({ResolveItemLabel? resolveItemLabel})
    : _resolveItemLabel = resolveItemLabel ?? ResolveItemLabel();

  final ResolveItemLabel _resolveItemLabel;

  /// Retorna o rótulo falado do item para o idioma informado.
  String call(BoardItem item, {LanguageCode language = LanguageCode.ptBr}) {
    return _resolveItemLabel(item, language: language);
  }
}
