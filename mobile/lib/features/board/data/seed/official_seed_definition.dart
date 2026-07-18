/**
 * @file official_seed_definition.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description definição de item oficial exportado do PWA
 * @motivation Representar o seed versionado com `parentSystemKey`, como no Dexie.
 */

import '../../domain/entities/board_item.dart';

/// Item oficial descrito no seed JSON do PWA.
class OfficialSeedDefinition {
  /// Cria a definição de seed.
  const OfficialSeedDefinition({
    required this.systemKey,
    required this.label,
    required this.type,
    this.parentSystemKey,
    this.emoji,
    this.composeMode = false,
    this.alarmTime,
    this.telephone,
    this.aliases = const [],
  });

  /// Chave técnica estável.
  final String systemKey;

  /// Rótulo base em português.
  final String label;

  /// Tipo funcional.
  final BoardItemType type;

  /// Pasta pai por chave técnica; nulo indica raiz.
  final String? parentSystemKey;

  /// Emoji do placeholder.
  final String? emoji;

  /// Indica composição de fala em pastas.
  final bool composeMode;

  /// Horário opcional de alarme.
  final String? alarmTime;

  /// Telefone para cards de emergência.
  final String? telephone;

  /// Aliases legados para localizar itens antigos sem `systemKey`.
  final List<String> aliases;

  /// Converte JSON exportado do `dexie-setup.js`.
  factory OfficialSeedDefinition.fromJson(Map<String, dynamic> json) {
    return OfficialSeedDefinition(
      systemKey: json['systemKey'] as String,
      label: json['label'] as String,
      type: BoardItemType.fromSerializedName(json['type'] as String),
      parentSystemKey: json['parentSystemKey'] as String?,
      emoji: json['emoji'] as String?,
      composeMode: json['composeMode'] == true,
      alarmTime: json['alarmTime'] as String?,
      telephone: json['telephone'] as String?,
      aliases: (json['aliases'] as List<dynamic>? ?? const [])
          .map((value) => value.toString())
          .toList(),
    );
  }
}
