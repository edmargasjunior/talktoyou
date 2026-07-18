/**
 * @file in_memory_alarm_scheduler.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description implementação substituível do agendador de alarmes
 * @motivation Validar agendamento/cancelamento testável enquanto o agendamento nativo aguarda plugins (notificações locais/alarm manager).
 */

import 'platform_services.dart';

/// Registro em memória de um alarme agendado.
class ScheduledAlarm {
  /// Cria um registro de alarme.
  const ScheduledAlarm({
    required this.itemId,
    required this.time,
    required this.label,
  });

  /// Item associado.
  final int itemId;

  /// Horário `HH:mm`.
  final String time;

  /// Rótulo exibido no disparo.
  final String label;
}

/// Implementação de [AlarmScheduler] baseada em mapa em memória.
///
/// O ambiente atual bloqueia plugins nativos (symlink/Developer Mode), então
/// esta implementação mantém a fila de alarmes agendados para validar o fluxo e
/// os testes. O disparo real em background e a UI de parar/confirmar dependem do
/// plugin nativo (por exemplo, notificações locais) e substituirão apenas este
/// provider, sem mudar domínio ou UI.
class InMemoryAlarmScheduler implements AlarmScheduler {
  final Map<int, ScheduledAlarm> _alarms = {};

  /// Alarmes atualmente agendados.
  Map<int, ScheduledAlarm> get scheduled => Map.unmodifiable(_alarms);

  @override
  Future<void> schedule({
    required int itemId,
    required String time,
    required String label,
  }) async {
    _alarms[itemId] = ScheduledAlarm(itemId: itemId, time: time, label: label);
  }

  @override
  Future<void> cancel(int itemId) async {
    _alarms.remove(itemId);
  }
}
