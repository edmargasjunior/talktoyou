/**
 * @file board_repository.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description contrato de repositório da prancha
 * @motivation Separar regras de navegação/consulta da prancha da tecnologia de persistência local.
 */

import '../entities/board_item.dart';
import '../entities/board_item_draft.dart';

/// Repositório da prancha CAA.
abstract interface class BoardRepository {
  /// Lista filhos diretos de uma pasta.
  ///
  /// O valor `0` representa a raiz, mantendo compatibilidade funcional com o
  /// campo `parentId` do PWA.
  Future<List<BoardItem>> getChildren(int parentId);

  /// Busca um item por identificador local.
  Future<BoardItem?> getById(int id);

  /// Lista todos os itens da prancha, ordenados de forma estável.
  Future<List<BoardItem>> getAll();

  /// Cria um item novo.
  Future<BoardItem> create(BoardItemDraft draft);

  /// Atualiza um item existente.
  Future<BoardItem> update(int id, BoardItemDraft draft);

  /// Exclui um item e todos os seus descendentes.
  Future<void> deleteRecursive(int id);

  /// Substitui toda a prancha por uma lista validada de itens.
  ///
  /// Usado por importação de backup com rollback lógico no controller.
  Future<void> replaceAll(List<BoardItem> items);

  /// Limpa dados do usuário e restaura a prancha oficial inicial.
  Future<void> resetToSeed();

  /// Retorna true quando mover o item para `newParentId` criaria ciclo.
  Future<bool> wouldCreateCycle({
    required int itemId,
    required int newParentId,
  });
}
