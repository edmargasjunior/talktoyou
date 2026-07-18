/**
 * @file placeholder_image_factory.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description placeholders SVG compatíveis com o PWA
 * @motivation Reproduzir `getPlaceholderImage()` do dexie-setup.js no mobile.
 */

/// Utilitários para placeholders de imagem do seed oficial.
abstract final class PlaceholderImageFactory {
  /// Indica se a imagem pode ser substituída por placeholder do sistema.
  static bool isSystemPlaceholder(String? image) {
    if (image == null || image.trim().isEmpty) {
      return true;
    }

    return image.startsWith('data:image/svg+xml');
  }

  /// Indica se a imagem é uma foto real do usuário.
  static bool isUserPhoto(String? image) {
    if (image == null || image.trim().isEmpty) {
      return false;
    }

    return !isSystemPlaceholder(image);
  }

  /// Gera SVG 300×300 com emoji centralizado.
  static String svgPlaceholder({
    required String label,
    String? emoji,
  }) {
    final icon = emoji?.trim().isNotEmpty == true ? emoji!.trim() : '💬';
    final encodedIcon = Uri.encodeComponent(icon);

    return "data:image/svg+xml;charset=UTF-8,"
        "<svg xmlns='http://www.w3.org/2000/svg' width='300' height='300' viewBox='0 0 300 300'>"
        "<rect width='100%' height='100%' fill='%23E3F2FD'/>"
        "<text x='50%' y='54%' dominant-baseline='middle' text-anchor='middle' "
        "font-size='82' font-family='Arial, sans-serif'>$encodedIcon</text>"
        "</svg>";
  }
}
