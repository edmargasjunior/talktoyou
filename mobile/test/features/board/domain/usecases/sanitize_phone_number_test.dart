/**
 * @file sanitize_phone_number_test.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description testes unitários da sanitização de telefone
 * @motivation Garantir discagem segura e que números vazios/ inválidos não disquem.
 */

import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_you_mobile/features/board/domain/usecases/sanitize_phone_number.dart';

void main() {
  final usecase = SanitizePhoneNumber();

  test('mantém apenas dígitos removendo formatação', () {
    expect(usecase('(31) 99999-9999'), '31999999999');
  });

  test('preserva o prefixo internacional +', () {
    expect(usecase('+55 31 99999-9999'), '+5531999999999');
  });

  test('retorna nulo para número vazio', () {
    expect(usecase(''), isNull);
    expect(usecase('   '), isNull);
  });

  test('retorna nulo quando não há dígitos', () {
    expect(usecase('sem número'), isNull);
  });

  test('retorna nulo para entrada nula', () {
    expect(usecase(null), isNull);
  });
}
