/**
 * @file board_item_model.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description mapper entre SQLite e entidade BoardItem
 * @motivation Isolar serialização de banco da entidade de domínio.
 */

import 'dart:convert';

import '../../../../core/database/talk_to_you_schema.dart';
import '../../domain/entities/board_item.dart';

/// Mapper entre registro SQLite e entidade de domínio.
class BoardItemModel {
  /// Cria o modelo a partir da entidade.
  const BoardItemModel({required this.entity});

  /// Entidade de domínio representada.
  final BoardItem entity;

  /// Converte a entidade para mapa persistível.
  Map<String, Object?> toMap() {
    return {
      TalkToYouSchema.id: entity.id,
      TalkToYouSchema.parentId: entity.parentId,
      TalkToYouSchema.type: entity.type.serializedName,
      TalkToYouSchema.label: entity.label,
      TalkToYouSchema.image: entity.image,
      TalkToYouSchema.audio: entity.audioPath,
      TalkToYouSchema.alarmTime: entity.alarmTime,
      TalkToYouSchema.telephone: entity.telephone,
      TalkToYouSchema.composeMode: entity.composeMode ? 1 : 0,
      TalkToYouSchema.systemKey: entity.systemKey,
      TalkToYouSchema.customLabels: jsonEncode(entity.customLabels),
      TalkToYouSchema.emoji: entity.emoji,
      TalkToYouSchema.isSystem: entity.isSystem ? 1 : 0,
    };
  }

  /// Converte mapa SQLite em entidade de domínio.
  static BoardItem fromMap(Map<String, Object?> map) {
    return BoardItem(
      id: map[TalkToYouSchema.id] as int,
      parentId: map[TalkToYouSchema.parentId] as int,
      type: BoardItemType.fromSerializedName(
        map[TalkToYouSchema.type] as String,
      ),
      label: map[TalkToYouSchema.label] as String,
      image: map[TalkToYouSchema.image] as String?,
      audioPath: map[TalkToYouSchema.audio] as String?,
      alarmTime: map[TalkToYouSchema.alarmTime] as String?,
      telephone: map[TalkToYouSchema.telephone] as String?,
      composeMode: map[TalkToYouSchema.composeMode] == 1,
      systemKey: map[TalkToYouSchema.systemKey] as String?,
      customLabels: _decodeLabels(
        map[TalkToYouSchema.customLabels] as String?,
      ),
      emoji: map[TalkToYouSchema.emoji] as String?,
      isSystem: map[TalkToYouSchema.isSystem] == 1,
    );
  }

  static Map<String, String> _decodeLabels(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return const {};
    }

    try {
      final decoded = jsonDecode(raw);

      if (decoded is! Map) {
        return const {};
      }

      final labels = <String, String>{};

      for (final entry in decoded.entries) {
        final key = entry.key?.toString();
        final value = entry.value?.toString().trim();

        if (key != null && value != null && value.isNotEmpty) {
          labels[key] = value;
        }
      }

      return labels;
    } on FormatException {
      return const {};
    }
  }
}
