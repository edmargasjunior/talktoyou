/**
 * @file media_providers.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description providers de mídia personalizada da prancha
 * @motivation Centralizar portas substituíveis de imagem e áudio enquanto os plugins nativos aguardam desbloqueio do ambiente.
 */

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/platform/media_services.dart';

/// Provider do serviço de preparo/otimização de imagem.
final imageMediaServiceProvider = Provider<ImageMediaService>((ref) {
  return InMemoryImageMediaService();
});

/// Provider do serviço de reprodução de áudio personalizado.
final customAudioServiceProvider = Provider<CustomAudioService>((ref) {
  return InMemoryCustomAudioService();
});
