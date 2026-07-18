/**
 * @file learning_phase.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description fases da máquina de estados do módulo Aprender
 * @motivation Preservar o fluxo CONFIG → PLAYING → SUCCESS do PWA em domínio tipado.
 */

/// Fases do módulo Aprender.
enum LearningPhase {
  /// Configuração/seleção de pasta.
  config,

  /// Desafio em andamento.
  playing,

  /// Sequência correta concluída.
  success,
}
