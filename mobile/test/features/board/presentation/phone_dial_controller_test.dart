/**
 * @file phone_dial_controller_test.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description testes do controller de discagem de emergência
 * @motivation Validar discagem segura: abre com número válido, ignora vazio e ignora não-telefone.
 */

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_you_mobile/core/platform/in_memory_dialer_service.dart';
import 'package:talk_to_you_mobile/features/board/domain/entities/board_item.dart';
import 'package:talk_to_you_mobile/features/board/presentation/providers/phone_providers.dart';

void main() {
  const momWithNumber = BoardItem(
    id: 802,
    parentId: 8,
    type: BoardItemType.emergencyPhone,
    label: 'Ligar mamãe',
    telephone: '+55 (31) 99999-9999',
  );

  const dadWithoutNumber = BoardItem(
    id: 803,
    parentId: 8,
    type: BoardItemType.emergencyPhone,
    label: 'Ligar papai',
    telephone: '',
  );

  const commonCard = BoardItem(
    id: 201,
    parentId: 2,
    type: BoardItemType.card,
    label: 'Sim',
  );

  test('abre discador com número sanitizado', () async {
    final dialer = InMemoryDialerService();
    final container = ProviderContainer(
      overrides: [dialerServiceProvider.overrideWithValue(dialer)],
    );
    addTearDown(container.dispose);

    final result = await container
        .read(phoneDialControllerProvider)
        .dial(momWithNumber);

    expect(result, DialAttempt.opened);
    expect(dialer.lastDialedNumber, '+5531999999999');
    expect(dialer.openCount, 1);
  });

  test('não disca quando o número está vazio', () async {
    final dialer = InMemoryDialerService();
    final container = ProviderContainer(
      overrides: [dialerServiceProvider.overrideWithValue(dialer)],
    );
    addTearDown(container.dispose);

    final result = await container
        .read(phoneDialControllerProvider)
        .dial(dadWithoutNumber);

    expect(result, DialAttempt.missingNumber);
    expect(dialer.openCount, 0);
  });

  test('ignora itens que não são de telefone', () async {
    final dialer = InMemoryDialerService();
    final container = ProviderContainer(
      overrides: [dialerServiceProvider.overrideWithValue(dialer)],
    );
    addTearDown(container.dispose);

    final result = await container
        .read(phoneDialControllerProvider)
        .dial(commonCard);

    expect(result, DialAttempt.notPhone);
    expect(dialer.openCount, 0);
  });
}
