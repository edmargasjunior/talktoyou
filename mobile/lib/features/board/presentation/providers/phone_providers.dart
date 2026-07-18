/**
 * @file phone_providers.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description providers do fluxo de telefone/emergência
 * @motivation Centralizar o discador substituível e a discagem segura de cards de emergência.
 */

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/platform/in_memory_dialer_service.dart';
import '../../../../core/platform/platform_services.dart';
import '../../domain/entities/board_item.dart';
import '../../domain/usecases/sanitize_phone_number.dart';

/// Resultado de uma tentativa de discagem a partir de um card.
enum DialAttempt {
  /// Discador aberto com número válido.
  opened,

  /// Número ausente/ inválido; não abriu o discador.
  missingNumber,

  /// Item não é do tipo telefone/emergência.
  notPhone,
}

/// Provider do serviço de discador atual.
///
/// Implementação substituível enquanto o discador nativo aguarda plugins. Abrir
/// o discador com `tel:` não efetua a ligação automaticamente.
final dialerServiceProvider = Provider<DialerService>((ref) {
  return InMemoryDialerService();
});

/// Provider do controller de discagem de cards de emergência.
final phoneDialControllerProvider = Provider<PhoneDialController>((ref) {
  return PhoneDialController(ref);
});

/// Orquestra a discagem segura de cards `emergency-phone`.
class PhoneDialController {
  /// Cria o controller.
  PhoneDialController(this._ref);

  final Ref _ref;
  final SanitizePhoneNumber _sanitize = SanitizePhoneNumber();

  /// Tenta abrir o discador para o item, sanitizando o número antes.
  Future<DialAttempt> dial(BoardItem item) async {
    if (!item.isEmergencyPhone) {
      return DialAttempt.notPhone;
    }

    final number = _sanitize(item.telephone);
    if (number == null) {
      return DialAttempt.missingNumber;
    }

    await _ref.read(dialerServiceProvider).openDialer(number);
    return DialAttempt.opened;
  }
}
