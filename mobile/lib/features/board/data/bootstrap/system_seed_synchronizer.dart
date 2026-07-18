/**
 * @file system_seed_synchronizer.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description sincronização versionada dos cards oficiais
 * @motivation Portar `syncSystemCards()` e `ensureSystemItem()` do dexie-setup.js.
 */

import '../../domain/entities/board_item.dart';
import '../datasources/board_local_data_source.dart';
import '../seed/official_seed_catalog.dart';
import '../seed/official_seed_definition.dart';
import '../seed/placeholder_image_factory.dart';

/// Sincroniza cards oficiais preservando personalizações do usuário.
class SystemSeedSynchronizer {
  /// Cria o sincronizador.
  const SystemSeedSynchronizer({
    required BoardLocalDataSource localDataSource,
    required OfficialSeedCatalog catalog,
  }) : _local = localDataSource,
       _catalog = catalog;

  final BoardLocalDataSource _local;
  final OfficialSeedCatalog _catalog;

  /// Executa a sincronização completa do seed.
  Future<void> sync() async {
    var systemItemsByKey = await _buildSystemMap();

    for (final seedItem in _catalog.items.where((item) => item.type.isFolder)) {
      await _ensureSystemItem(seedItem, systemItemsByKey);
    }

    systemItemsByKey = await _buildSystemMap();

    for (final seedItem in _catalog.items.where(
      (item) => !item.type.isFolder,
    )) {
      await _ensureSystemItem(seedItem, systemItemsByKey);
    }
  }

  Future<Map<String, BoardItem>> _buildSystemMap() async {
    final allItems = await _local.getAll();
    final map = <String, BoardItem>{};

    for (final item in allItems) {
      final key = item.systemKey;
      if (key != null && key.isNotEmpty) {
        map[key] = item;
      }
    }

    return map;
  }

  Future<void> _ensureSystemItem(
    OfficialSeedDefinition seedItem,
    Map<String, BoardItem> systemItemsByKey,
  ) async {
    final parentId = _parentIdFromSeed(seedItem, systemItemsByKey);
    var existingItem = systemItemsByKey[seedItem.systemKey];

    existingItem ??= await _findExistingItemBySeed(seedItem, parentId);

    if (existingItem == null) {
      final item = BoardItem(
        id: await _local.nextId(),
        parentId: parentId,
        type: seedItem.type,
        label: seedItem.label,
        image: PlaceholderImageFactory.svgPlaceholder(
          label: seedItem.label,
          emoji: seedItem.emoji,
        ),
        alarmTime: _normalizeOptional(seedItem.alarmTime),
        telephone: _normalizeOptional(seedItem.telephone),
        composeMode: seedItem.type.isFolder && seedItem.composeMode,
        systemKey: seedItem.systemKey,
        isSystem: true,
        emoji: seedItem.emoji ?? '💬',
      );

      await _local.insert(item);
      if (item.systemKey != null) {
        systemItemsByKey[item.systemKey!] = item;
      }
      return;
    }

    final updated = BoardItem(
      id: existingItem.id,
      parentId: parentId,
      type: seedItem.type,
      label: existingItem.label,
      image: _resolveImage(existingItem, seedItem),
      audioPath: existingItem.audioPath,
      alarmTime: existingItem.alarmTime ?? _normalizeOptional(seedItem.alarmTime),
      telephone: existingItem.telephone ?? _normalizeOptional(seedItem.telephone),
      composeMode: seedItem.type.isFolder
          ? seedItem.composeMode
          : false,
      systemKey: seedItem.systemKey,
      isSystem: true,
      customLabels: existingItem.customLabels,
      emoji: seedItem.emoji ?? existingItem.emoji ?? '💬',
    );

    await _local.update(updated);
    systemItemsByKey[seedItem.systemKey] = updated;
  }

  String? _resolveImage(BoardItem existingItem, OfficialSeedDefinition seedItem) {
    if (PlaceholderImageFactory.isUserPhoto(existingItem.image)) {
      return existingItem.image;
    }

    return PlaceholderImageFactory.svgPlaceholder(
      label: seedItem.label,
      emoji: seedItem.emoji ?? existingItem.emoji,
    );
  }

  Future<BoardItem?> _findExistingItemBySeed(
    OfficialSeedDefinition seedItem,
    int parentId,
  ) async {
    final labelsToSearch = <String>{
      _normalizeLabel(seedItem.label),
      ...seedItem.aliases.map(_normalizeLabel),
    };

    final siblings = await _local.getChildren(parentId);

    for (final sibling in siblings) {
      if (sibling.systemKey != null && sibling.systemKey!.isNotEmpty) {
        continue;
      }

      if (labelsToSearch.contains(_normalizeLabel(sibling.label))) {
        return sibling;
      }
    }

    return null;
  }

  int _parentIdFromSeed(
    OfficialSeedDefinition seedItem,
    Map<String, BoardItem> systemItemsByKey,
  ) {
    final parentKey = seedItem.parentSystemKey;
    if (parentKey == null || parentKey.isEmpty) {
      return 0;
    }

    final parent = systemItemsByKey[parentKey];
    return parent?.id ?? 0;
  }

  String? _normalizeOptional(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }

    return trimmed;
  }

  String _normalizeLabel(String value) => value.trim().toLowerCase();
}

extension on BoardItemType {
  bool get isFolder => this == BoardItemType.folder;
}
