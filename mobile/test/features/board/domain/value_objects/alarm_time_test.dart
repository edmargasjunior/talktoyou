/**
 * @file alarm_time_test.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description testes do value object de horário de alarme
 * @motivation Garantir que apenas horários HH:mm válidos sejam aceitos para agendamento.
 */

import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_you_mobile/features/board/domain/value_objects/alarm_time.dart';

void main() {
  test('interpreta HH:mm válido', () {
    final alarm = AlarmTime.tryParse('07:05');

    expect(alarm, isNotNull);
    expect(alarm!.formatted, '07:05');
  });

  test('normaliza horário com hora de um dígito', () {
    expect(AlarmTime.tryParse('6:20')?.formatted, '06:20');
  });

  test('retorna nulo para vazio ou nulo', () {
    expect(AlarmTime.tryParse(''), isNull);
    expect(AlarmTime.tryParse('   '), isNull);
    expect(AlarmTime.tryParse(null), isNull);
  });

  test('retorna nulo para horas ou minutos fora do intervalo', () {
    expect(AlarmTime.tryParse('24:00'), isNull);
    expect(AlarmTime.tryParse('10:60'), isNull);
  });

  test('retorna nulo para formatos inválidos', () {
    expect(AlarmTime.tryParse('0730'), isNull);
    expect(AlarmTime.tryParse('7h30'), isNull);
    expect(AlarmTime.tryParse('sete'), isNull);
  });
}
