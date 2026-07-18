/**
 * @file alarm_time.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description value object de horário de alarme (HH:mm)
 * @motivation Garantir que apenas horários válidos sejam agendados, preservando o formato HH:mm do PWA.
 */

/// Horário de alarme validado no formato 24h `HH:mm`.
class AlarmTime {
  const AlarmTime._(this.hour, this.minute);

  /// Hora (0-23).
  final int hour;

  /// Minuto (0-59).
  final int minute;

  /// Tenta interpretar um texto `HH:mm`, retornando `null` se inválido.
  ///
  /// Texto vazio ou nulo retorna `null` (sem alarme).
  static AlarmTime? tryParse(String? raw) {
    final value = raw?.trim();

    if (value == null || value.isEmpty) {
      return null;
    }

    final match = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(value);
    if (match == null) {
      return null;
    }

    final hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);

    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      return null;
    }

    return AlarmTime._(hour, minute);
  }

  /// Retorna o horário normalizado como `HH:mm`.
  String get formatted {
    final hh = hour.toString().padLeft(2, '0');
    final mm = minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  @override
  bool operator ==(Object other) =>
      other is AlarmTime && other.hour == hour && other.minute == minute;

  @override
  int get hashCode => Object.hash(hour, minute);
}
