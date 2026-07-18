/**
 * @file app_media_storage.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description contrato de armazenamento privado de mídia do usuário
 * @motivation Isolar arquivos de imagem/áudio do diretório privado do app para reset LGPD.
 */

import 'dart:io';

/// Porta para diretório privado de mídia do usuário.
abstract interface class AppMediaStorage {
  /// Retorna o diretório privado de mídia do usuário.
  Future<Directory> userMediaDirectory();

  /// Remove todos os arquivos de mídia do usuário.
  Future<void> deleteAllUserMedia();
}
