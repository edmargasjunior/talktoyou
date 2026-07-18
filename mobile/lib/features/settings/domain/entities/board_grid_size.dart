/**
 * @file board_grid_size.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description opções de tamanho/quantidade de colunas da prancha
 * @motivation Preservar a configuração de grade do PWA (automático e 2 a 5 colunas) como value object tipado.
 */

/// Tamanhos de grade suportados pela prancha.
enum BoardGridSize {
  /// Layout automático por largura disponível.
  auto('auto', null),

  /// Duas colunas (baixa visão).
  two('2', 2),

  /// Três colunas.
  three('3', 3),

  /// Quatro colunas.
  four('4', 4),

  /// Cinco colunas (mini).
  five('5', 5);

  const BoardGridSize(this.storageValue, this.columns);

  /// Valor persistido, compatível com a preferência do PWA.
  final String storageValue;

  /// Número fixo de colunas, ou `null` quando automático.
  final int? columns;

  /// Resolve o tamanho a partir do valor persistido, com fallback automático.
  static BoardGridSize fromStorage(String? value) {
    return BoardGridSize.values.firstWhere(
      (size) => size.storageValue == value,
      orElse: () => BoardGridSize.auto,
    );
  }
}
