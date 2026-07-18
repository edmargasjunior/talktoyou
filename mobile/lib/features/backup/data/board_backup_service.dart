/**
 * @file board_backup_service.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description serviço de exportação/importação de backup JSON v3
 * @motivation Preservar compatibilidade com o envelope TalkToYou v3 do PWA, validando estrutura antes de substituir dados locais.
 */

import 'dart:convert';

import '../../../core/errors/app_failure.dart';
import '../../../core/version/talk_to_you_versions.dart';
import '../../../shared/domain/value_objects/language_code.dart';
import '../../board/domain/entities/board_item.dart';

/// Versão do formato JSON de backup compatível com o PWA.
const kTalkToYouBackupFormatVersion = 3;

/// Quantidade máxima de itens aceita, alinhada ao PWA.
const kTalkToYouBackupMaxItems = 2000;

/// Tamanho máximo de texto JSON aceito (~20 MB), alinhado ao PWA.
const kTalkToYouBackupMaxJsonChars = 20 * 1024 * 1024;

/// Serviço puro para exportar e importar backup da prancha.
class BoardBackupService {
  /// Exporta itens da prancha para JSON TalkToYou v3.
  String exportToJson(
    List<BoardItem> items, {
    LanguageCode language = LanguageCode.ptBr,
    DateTime? exportedAt,
  }) {
    final backup = <String, Object?>{
      'app': 'TalkToYou',
      'version': kTalkToYouBackupFormatVersion,
      'appVersion': TalkToYouVersions.appVersion,
      'seedVersion': TalkToYouVersions.seedVersion,
      'dbSchemaVersion': TalkToYouVersions.databaseSchemaVersion,
      'exportedAt': (exportedAt ?? DateTime.now()).toUtc().toIso8601String(),
      'language': language.value,
      'items': items.map(_itemToJson).toList(),
    };

    return const JsonEncoder.withIndent('  ').convert(backup);
  }

  /// Importa JSON v3 (ou formatos legados aceitos pelo PWA) para itens.
  List<BoardItem> importFromJson(String rawJson) {
    if (rawJson.length > kTalkToYouBackupMaxJsonChars) {
      throw const AppFailure(
        code: 'backup.too_large',
        message: 'O arquivo de backup é muito grande.',
      );
    }

    final Object? parsed;

    try {
      parsed = jsonDecode(rawJson);
    } on FormatException {
      throw const AppFailure(
        code: 'backup.invalid_json',
        message: 'Arquivo inválido ou corrompido.',
      );
    }

    final itemsJson = _extractItems(parsed);

    if (itemsJson.isEmpty || itemsJson.length > kTalkToYouBackupMaxItems) {
      throw const AppFailure(
        code: 'backup.invalid_count',
        message: 'Backup inválido: quantidade de itens fora do limite.',
      );
    }

    final items = <BoardItem>[];
    final usedIds = <int>{};

    for (var index = 0; index < itemsJson.length; index++) {
      final item = _itemFromJson(itemsJson[index], index: index);

      if (!usedIds.add(item.id)) {
        throw const AppFailure(
          code: 'backup.duplicated_id',
          message: 'Backup inválido: ids duplicados.',
        );
      }

      items.add(item);
    }

    _validateHierarchy(items);
    return items;
  }

  Map<String, Object?> _itemToJson(BoardItem item) {
    return <String, Object?>{
      'id': item.id,
      'parentId': item.parentId,
      'type': item.type.serializedName,
      'label': item.label,
      if (item.image != null) 'image': item.image,
      if (item.audioPath != null) 'audioPath': item.audioPath,
      if (item.alarmTime != null) 'alarmTime': item.alarmTime,
      if (item.telephone != null) 'telephone': item.telephone,
      'composeMode': item.composeMode,
      if (item.systemKey != null) 'systemKey': item.systemKey,
      'isSystem': item.isSystem,
      if (item.customLabels.isNotEmpty) 'customLabels': item.customLabels,
      if (item.emoji != null) 'emoji': item.emoji,
    };
  }

  List<Object?> _extractItems(Object? parsed) {
    if (parsed is List) {
      return parsed;
    }

    if (parsed is! Map<String, Object?>) {
      throw const AppFailure(
        code: 'backup.invalid_type',
        message: 'Backup inválido: estrutura não reconhecida.',
      );
    }

    final isTalkToYou = parsed['app'] == 'TalkToYou';
    final version = parsed['version'];
    final items = parsed['items'];

    if (isTalkToYou && version != kTalkToYouBackupFormatVersion) {
      throw const AppFailure(
        code: 'backup.invalid_version',
        message: 'Backup inválido: versão incompatível.',
      );
    }

    if (items is! List) {
      throw const AppFailure(
        code: 'backup.invalid_items',
        message: 'Backup inválido: itens ausentes.',
      );
    }

    if (isTalkToYou && parsed['exportedAt'] is! String) {
      throw const AppFailure(
        code: 'backup.invalid_exported_at',
        message: 'Backup inválido: data de exportação ausente.',
      );
    }

    return items;
  }

  BoardItem _itemFromJson(Object? raw, {required int index}) {
    if (raw is! Map<String, Object?>) {
      throw AppFailure(
        code: 'backup.invalid_item',
        message: 'Backup inválido: item $index não é um objeto.',
      );
    }

    final label = _string(raw['label'])?.trim();

    if (label == null || label.isEmpty) {
      throw AppFailure(
        code: 'backup.invalid_label',
        message: 'Backup inválido: item $index sem nome.',
      );
    }

    final typeText = _string(raw['type']);
    final type = _parseType(typeText, index);

    return BoardItem(
      id: _int(raw['id']) ?? index + 1,
      parentId: _int(raw['parentId']) ?? 0,
      type: type,
      label: label,
      image: _emptyToNull(_string(raw['image'])),
      audioPath: _emptyToNull(
        _string(raw['audioPath']) ?? _string(raw['audioBlobBase64']),
      ),
      alarmTime: _emptyToNull(_string(raw['alarmTime'])),
      telephone: type == BoardItemType.emergencyPhone
          ? _emptyToNull(_string(raw['telephone']))
          : null,
      composeMode: type == BoardItemType.folder && _bool(raw['composeMode']),
      systemKey: _emptyToNull(_string(raw['systemKey'])),
      isSystem: _bool(raw['isSystem']),
      customLabels: _customLabels(raw['customLabels']),
      emoji: _emptyToNull(_string(raw['emoji'])),
    );
  }

  BoardItemType _parseType(String? value, int index) {
    if (value == null) {
      throw AppFailure(
        code: 'backup.invalid_type',
        message: 'Backup inválido: item $index sem tipo.',
      );
    }

    try {
      return BoardItemType.fromSerializedName(value);
    } on ArgumentError {
      throw AppFailure(
        code: 'backup.invalid_type',
        message: 'Backup inválido: tipo do item $index não suportado.',
      );
    }
  }

  void _validateHierarchy(List<BoardItem> items) {
    final byId = {for (final item in items) item.id: item};

    for (final item in items) {
      if (item.id <= 0) {
        throw const AppFailure(
          code: 'backup.invalid_id',
          message: 'Backup inválido: id de item inválido.',
        );
      }

      if (item.parentId == 0) {
        continue;
      }

      final parent = byId[item.parentId];

      if (parent == null || !parent.isFolder) {
        throw const AppFailure(
          code: 'backup.invalid_parent',
          message: 'Backup inválido: hierarquia de itens inválida.',
        );
      }
    }
  }

  Map<String, String> _customLabels(Object? raw) {
    if (raw is! Map) {
      return const {};
    }

    final labels = <String, String>{};

    for (final entry in raw.entries) {
      final key = entry.key?.toString();
      final value = entry.value?.toString().trim();

      if (key != null && value != null && value.isNotEmpty) {
        labels[key] = value;
      }
    }

    return labels;
  }

  String? _string(Object? value) => value is String ? value : null;

  int? _int(Object? value) {
    if (value is int) {
      return value;
    }

    if (value is String) {
      return int.tryParse(value);
    }

    return null;
  }

  bool _bool(Object? value) => value == true || value == 'true';

  String? _emptyToNull(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
