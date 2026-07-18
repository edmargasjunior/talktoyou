/**
 * @file seed_board_repository.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description repositório em memória baseado no seed oficial
 * @motivation Permitir CRUD estrutural testável enquanto a persistência SQLite aguarda desbloqueio de plugins nativos no ambiente.
 */

import '../../../../core/errors/app_failure.dart';
import '../../domain/entities/board_item.dart';
import '../../domain/entities/board_item_draft.dart';
import '../../domain/repositories/board_repository.dart';
import '../../domain/value_objects/alarm_time.dart';
import '../datasources/official_seed_data_source.dart';

/// Repositório temporário de prancha carregado do seed oficial.
///
/// A Sprint 4 adiciona mutações em memória para validar o fluxo de CRUD sem
/// acoplar UI/domínio a SQLite. A implementação persistente substituirá este
/// provider mantendo o contrato.
class SeedBoardRepository implements BoardRepository {
  /// Cria o repositório com uma lista opcional para testes.
  SeedBoardRepository({List<BoardItem>? seedItems})
    : _items = [...seedItems ?? OfficialSeedDataSource.items];

  final List<BoardItem> _items;

  @override
  Future<List<BoardItem>> getChildren(int parentId) async {
    final children = _items.where((item) => item.parentId == parentId).toList()
      ..sort((a, b) => a.id.compareTo(b.id));

    return children;
  }

  @override
  Future<BoardItem?> getById(int id) async {
    for (final item in _items) {
      if (item.id == id) {
        return item;
      }
    }

    return null;
  }

  @override
  Future<List<BoardItem>> getAll() async {
    return [..._items]..sort(_compareItems);
  }

  @override
  Future<BoardItem> create(BoardItemDraft draft) async {
    await _validateDraft(draft);

    final item = BoardItem(
      id: _nextId(),
      parentId: draft.parentId,
      type: draft.type,
      label: draft.label.trim(),
      image: _trimToNull(draft.image),
      audioPath: _trimToNull(draft.audioPath),
      telephone: draft.type == BoardItemType.emergencyPhone
          ? _trimToNull(draft.telephone)
          : null,
      alarmTime: _resolveAlarmTime(draft),
      composeMode: draft.type == BoardItemType.folder && draft.composeMode,
      customLabels: _normalizeCustomLabels(draft.customLabels),
      isSystem: false,
    );

    _items.add(item);
    return item;
  }

  @override
  Future<BoardItem> update(int id, BoardItemDraft draft) async {
    final index = _items.indexWhere((item) => item.id == id);

    if (index == -1) {
      throw const AppFailure(
        code: 'board.item_not_found',
        message: 'Item não encontrado.',
      );
    }

    await _validateDraft(draft, editingId: id);

    final current = _items[index];
    final updated = BoardItem(
      id: current.id,
      parentId: draft.parentId,
      type: draft.type,
      label: draft.label.trim(),
      image: _trimToNull(draft.image),
      audioPath: _trimToNull(draft.audioPath),
      alarmTime: _resolveAlarmTime(draft),
      telephone: draft.type == BoardItemType.emergencyPhone
          ? _trimToNull(draft.telephone)
          : null,
      composeMode: draft.type == BoardItemType.folder && draft.composeMode,
      systemKey: current.systemKey,
      isSystem: current.isSystem,
      customLabels: _normalizeCustomLabels(draft.customLabels),
      emoji: current.emoji,
    );

    _items[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteRecursive(int id) async {
    if (!_items.any((item) => item.id == id)) {
      throw const AppFailure(
        code: 'board.item_not_found',
        message: 'Item não encontrado.',
      );
    }

    final idsToDelete = <int>{id};
    var changed = true;

    while (changed) {
      changed = false;
      for (final item in _items) {
        if (idsToDelete.contains(item.parentId) && idsToDelete.add(item.id)) {
          changed = true;
        }
      }
    }

    _items.removeWhere((item) => idsToDelete.contains(item.id));
  }

  @override
  Future<void> replaceAll(List<BoardItem> items) async {
    _validateReplacementItems(items);
    _items
      ..clear()
      ..addAll(items);
  }

  @override
  Future<void> resetToSeed() async {
    _items
      ..clear()
      ..addAll(OfficialSeedDataSource.items);
  }

  @override
  Future<bool> wouldCreateCycle({
    required int itemId,
    required int newParentId,
  }) async {
    if (newParentId == 0) {
      return false;
    }

    if (newParentId == itemId) {
      return true;
    }

    var currentParent = newParentId;

    while (currentParent != 0) {
      if (currentParent == itemId) {
        return true;
      }

      final parent = await getById(currentParent);
      if (parent == null) {
        return false;
      }

      currentParent = parent.parentId;
    }

    return false;
  }

  Future<void> _validateDraft(BoardItemDraft draft, {int? editingId}) async {
    if (draft.label.trim().isEmpty) {
      throw const AppFailure(
        code: 'board.label_required',
        message: 'O nome do item é obrigatório.',
      );
    }

    if (draft.parentId != 0) {
      final parent = await getById(draft.parentId);

      if (parent == null || !parent.isFolder) {
        throw const AppFailure(
          code: 'board.invalid_parent',
          message: 'Selecione uma pasta pai válida.',
        );
      }
    }

    if (editingId != null &&
        await wouldCreateCycle(
          itemId: editingId,
          newParentId: draft.parentId,
        )) {
      throw const AppFailure(
        code: 'board.cycle_blocked',
        message: 'Uma pasta não pode ser movida para dentro dela mesma.',
      );
    }

    final rawAlarm = draft.alarmTime?.trim();
    if (rawAlarm != null &&
        rawAlarm.isNotEmpty &&
        AlarmTime.tryParse(rawAlarm) == null) {
      throw const AppFailure(
        code: 'board.invalid_alarm',
        message: 'Informe um horário válido no formato HH:mm.',
      );
    }
  }

  /// Resolve o alarme apenas para cards, normalizando `HH:mm` ou nulo.
  String? _resolveAlarmTime(BoardItemDraft draft) {
    if (draft.type != BoardItemType.card) {
      return null;
    }

    return AlarmTime.tryParse(draft.alarmTime)?.formatted;
  }

  int _nextId() {
    if (_items.isEmpty) {
      return 1;
    }

    return _items.map((item) => item.id).reduce((a, b) => a > b ? a : b) + 1;
  }

  int _compareItems(BoardItem a, BoardItem b) {
    final parentCompare = a.parentId.compareTo(b.parentId);
    if (parentCompare != 0) {
      return parentCompare;
    }

    return a.id.compareTo(b.id);
  }

  String? _trimToNull(String? value) {
    final trimmed = value?.trim();

    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }

    return trimmed;
  }

  /// Remove entradas vazias do mapa de rótulos personalizados.
  Map<String, String> _normalizeCustomLabels(Map<String, String> labels) {
    final normalized = <String, String>{};

    for (final entry in labels.entries) {
      final value = entry.value.trim();
      if (value.isNotEmpty) {
        normalized[entry.key] = value;
      }
    }

    return normalized;
  }

  void _validateReplacementItems(List<BoardItem> items) {
    if (items.isEmpty) {
      throw const AppFailure(
        code: 'backup.empty_items',
        message: 'O backup não contém itens.',
      );
    }

    final ids = <int>{};

    for (final item in items) {
      if (item.id <= 0 || !ids.add(item.id)) {
        throw const AppFailure(
          code: 'backup.invalid_id',
          message: 'O backup contém ids inválidos ou duplicados.',
        );
      }

      if (item.label.trim().isEmpty) {
        throw const AppFailure(
          code: 'backup.invalid_label',
          message: 'O backup contém item sem nome.',
        );
      }
    }

    for (final item in items) {
      if (item.parentId == 0) {
        continue;
      }

      final parent = items.where((candidate) => candidate.id == item.parentId);

      if (parent.isEmpty || !parent.first.isFolder) {
        throw const AppFailure(
          code: 'backup.invalid_parent',
          message: 'O backup contém hierarquia inválida.',
        );
      }
    }
  }
}
