/**
 * @file clock.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description relógio injetável para lógica sensível a tempo
 * @motivation Tornar o debounce anti-toque determinístico e testável, sem depender de DateTime.now direto no domínio.
 */

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Assinatura de um relógio que retorna o instante atual.
typedef Clock = DateTime Function();

/// Provider do relógio da aplicação.
///
/// Em testes, pode ser sobrescrito para controlar o tempo e validar o debounce.
final clockProvider = Provider<Clock>((ref) => DateTime.now);
