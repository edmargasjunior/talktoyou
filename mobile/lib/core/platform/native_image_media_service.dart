/**
 * @file native_image_media_service.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description captura e compressão de imagens de cards
 * @motivation Reproduzir o fluxo FileReader + Canvas 300×300 JPEG 0.7 do PWA.
 */

import 'dart:convert';
import 'dart:io';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';

import 'media_services.dart';

/// Serviço nativo de imagem com compressão compatível com o PWA.
class NativeImageMediaService implements ImageMediaService {
  /// Cria o serviço.
  NativeImageMediaService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// Abre a galeria e retorna JPEG 300×300 em data URL.
  Future<String?> pickFromGallery() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      maxHeight: 1200,
      imageQuality: 90,
    );

    if (picked == null) {
      return null;
    }

    return compressFileToDataUrl(picked.path);
  }

  /// Abre a câmera e retorna JPEG 300×300 em data URL.
  Future<String?> captureFromCamera() async {
    final picked = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 1200,
      maxHeight: 1200,
      imageQuality: 90,
    );

    if (picked == null) {
      return null;
    }

    return compressFileToDataUrl(picked.path);
  }

  /// Comprime arquivo local para data URL JPEG 300×300 (qualidade 0.7).
  Future<String?> compressFileToDataUrl(String path) async {
    final bytes = await FlutterImageCompress.compressWithFile(
      path,
      minWidth: 300,
      minHeight: 300,
      quality: 70,
      format: CompressFormat.jpeg,
    );

    if (bytes == null) {
      return null;
    }

    return 'data:image/jpeg;base64,${base64Encode(bytes)}';
  }

  @override
  Future<String?> optimizeImageReference(String? rawReference) async {
    final reference = rawReference?.trim();
    if (reference == null || reference.isEmpty) {
      return null;
    }

    if (reference.startsWith('data:image/')) {
      return await _compressDataUrl(reference);
    }

    final file = File(reference);
    if (file.existsSync()) {
      return compressFileToDataUrl(reference);
    }

    return reference;
  }

  Future<String?> _compressDataUrl(String dataUrl) async {
    final commaIndex = dataUrl.indexOf(',');
    if (commaIndex < 0) {
      return dataUrl;
    }

    final encoded = dataUrl.substring(commaIndex + 1);
    final bytes = base64Decode(encoded);
    final compressed = await FlutterImageCompress.compressWithList(
      bytes,
      minWidth: 300,
      minHeight: 300,
      quality: 70,
      format: CompressFormat.jpeg,
    );

    return 'data:image/jpeg;base64,${base64Encode(compressed)}';
  }
}
