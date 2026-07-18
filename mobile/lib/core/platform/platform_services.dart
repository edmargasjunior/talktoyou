/**
 * @file platform_services.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description contratos de serviços nativos usados pelas próximas Sprints
 * @motivation Isolar APIs de plataforma para que TTS, microfone, discador e alarmes sejam testáveis e substituíveis.
 */

/// Porta para síntese de voz e reprodução de fala.
abstract interface class SpeechService {
  /// Fala o texto informado e resolve quando a reprodução terminar.
  ///
  /// [voiceName], [rate] e [pitch] são preferências opcionais de voz, herdadas
  /// da configuração do PWA (`talktoyou_voice`, `rate`, `pitch`).
  Future<void> speak(
    String text, {
    String? languageCode,
    String? voiceName,
    double? rate,
    double? pitch,
  });
}

/// Porta para abertura segura do discador.
abstract interface class DialerService {
  /// Abre o discador com o número informado, sem efetuar ligação automática.
  Future<void> openDialer(String telephone);
}

/// Porta para agendamento de alarmes/notificações locais.
abstract interface class AlarmScheduler {
  /// Agenda um alarme local associado a um item da prancha.
  Future<void> schedule({
    required int itemId,
    required String time,
    required String label,
  });

  /// Cancela o alarme associado a um item.
  Future<void> cancel(int itemId);
}
