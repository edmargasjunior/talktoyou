/**
 * @file in_memory_dialer_service.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description implementação substituível do discador
 * @motivation Validar o fluxo de discagem segura enquanto o discador nativo (url_launcher/tel:) aguarda desbloqueio de plugins.
 */

import 'platform_services.dart';

/// Implementação de [DialerService] que registra a última discagem solicitada.
///
/// O ambiente atual bloqueia plugins nativos (symlink/Developer Mode), então
/// esta implementação garante o fluxo completo (sanitização, feedback e testes)
/// sem depender de `url_launcher`. A troca pelo discador nativo, que abre o
/// discador com `tel:` sem ligar automaticamente, substituirá apenas o provider.
class InMemoryDialerService implements DialerService {
  /// Último número enviado ao discador.
  String? lastDialedNumber;

  /// Quantidade de aberturas de discador solicitadas.
  int openCount = 0;

  @override
  Future<void> openDialer(String telephone) async {
    lastDialedNumber = telephone;
    openCount++;
  }
}
