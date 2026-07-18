/**
 * @file board_local_data_source.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description contrato de acesso local aos itens da prancha
 * @motivation Isolar SQL do repositório de domínio.
 */

import '../../domain/entities/board_item.dart';

/// Porta de leitura/escrita local da prancha.
abstract interface class BoardLocalDataSource {
  /// Lista filhos diretos de uma pasta.
  Future<List<BoardItem>> getChildren(int parentId);

  /// Busca item por id.
  Future<BoardItem?> getById(int id);

  /// Lista todos os itens.
  Future<List<BoardItem>> getAll();

  /// Insere um item.
  Future<void> insert(BoardItem item);

  /// Atualiza um item existente.
  Future<void> update(BoardItem item);

  /// Remove ids informados.
  Future<void> deleteIds(Set<int> ids);

  /// Substitui todos os itens em transação.
  Future<void> replaceAll(List<BoardItem> items);

  /// Limpa a tabela e insere o seed oficial.
  Future<void> clearAndInsertSeed(List<BoardItem> seed);

  /// Retorna o próximo id disponível.
  Future<int> nextId();

  /// Conta itens persistidos.
  Future<int> countItems();

  /// Conta itens oficiais com `systemKey`.
  Future<int> countSystemItems();

  /// Remove todos os itens da tabela.
  Future<void> deleteAll();
}
