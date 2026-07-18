/**
 * @file support_content_catalog.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description catálogo localizado de ajuda, privacidade e apoio
 * @motivation Entregar conteúdo auxiliar por idioma sem depender das páginas HTML do PWA.
 */

import '../../../shared/domain/value_objects/language_code.dart';

/// Conteúdo textual localizado de uma página auxiliar.
class SupportContent {
  /// Cria conteúdo auxiliar.
  const SupportContent({required this.title, required this.sections});

  /// Título da página.
  final String title;

  /// Seções da página.
  final List<SupportSection> sections;
}

/// Seção de conteúdo auxiliar.
class SupportSection {
  /// Cria uma seção.
  const SupportSection({required this.heading, required this.body});

  /// Título da seção.
  final String heading;

  /// Parágrafos da seção.
  final List<String> body;
}

/// Catálogo de conteúdo auxiliar por idioma.
abstract final class SupportContentCatalog {
  /// Chave PIX institucional herdada do PWA.
  static const pixKey = '260675cd-dd42-4c90-9154-9b684c386dcd';

  /// Conteúdo de ajuda/manual.
  static SupportContent help(LanguageCode language) {
    return switch (language) {
      LanguageCode.ptBr => _helpPt,
      LanguageCode.enUs => _helpEn,
      LanguageCode.esEs => _helpEs,
    };
  }

  /// Conteúdo de privacidade.
  static SupportContent privacy(LanguageCode language) {
    return switch (language) {
      LanguageCode.ptBr => _privacyPt,
      LanguageCode.enUs => _privacyEn,
      LanguageCode.esEs => _privacyEs,
    };
  }

  /// Conteúdo de apoio/PIX.
  static SupportContent donation(LanguageCode language) {
    return switch (language) {
      LanguageCode.ptBr => _donationPt,
      LanguageCode.enUs => _donationEn,
      LanguageCode.esEs => _donationEs,
    };
  }

  static const _helpPt = SupportContent(
    title: 'Ajuda / Manual',
    sections: [
      SupportSection(
        heading: 'Como usar a prancha',
        body: [
          'Toque em uma pasta para abrir seus cards.',
          'Toque em um card para falar o rótulo exibido ou tocar o áudio personalizado.',
        ],
      ),
      SupportSection(
        heading: 'Personalização',
        body: [
          'Use Gerenciar itens para criar, editar e excluir cards ou pastas.',
          'Você pode configurar imagem, áudio, telefone de emergência, alarme e rótulos por idioma.',
        ],
      ),
      SupportSection(
        heading: 'Backup',
        body: [
          'Exporte um backup antes de limpar dados ou trocar de aparelho.',
          'O formato JSON v3 é compatível com o TalkToYou Web.',
        ],
      ),
    ],
  );

  static const _helpEn = SupportContent(
    title: 'Help / Manual',
    sections: [
      SupportSection(
        heading: 'Using the board',
        body: [
          'Tap a folder to open its cards.',
          'Tap a card to speak the displayed label or play the custom audio.',
        ],
      ),
      SupportSection(
        heading: 'Customization',
        body: [
          'Use Manage items to create, edit and delete cards or folders.',
          'You can configure image, audio, emergency phone, alarm and per-language labels.',
        ],
      ),
      SupportSection(
        heading: 'Backup',
        body: [
          'Export a backup before clearing data or changing devices.',
          'The JSON v3 format is compatible with TalkToYou Web.',
        ],
      ),
    ],
  );

  static const _helpEs = SupportContent(
    title: 'Ayuda / Manual',
    sections: [
      SupportSection(
        heading: 'Cómo usar el tablero',
        body: [
          'Toque una carpeta para abrir sus tarjetas.',
          'Toque una tarjeta para hablar la etiqueta mostrada o reproducir el audio personalizado.',
        ],
      ),
      SupportSection(
        heading: 'Personalización',
        body: [
          'Use Gestionar elementos para crear, editar y eliminar tarjetas o carpetas.',
          'Puede configurar imagen, audio, teléfono de emergencia, alarma y etiquetas por idioma.',
        ],
      ),
      SupportSection(
        heading: 'Copia de seguridad',
        body: [
          'Exporte una copia antes de limpiar datos o cambiar de dispositivo.',
          'El formato JSON v3 es compatible con TalkToYou Web.',
        ],
      ),
    ],
  );

  static const _privacyPt = SupportContent(
    title: 'Privacidade',
    sections: [
      SupportSection(
        heading: 'Local-first',
        body: [
          'O TalkToYou foi projetado para funcionar com dados locais.',
          'Cards, preferências, imagens e áudios ficam no dispositivo até que o cuidador exporte um backup.',
        ],
      ),
      SupportSection(
        heading: 'Permissões',
        body: [
          'Recursos como câmera, microfone, arquivos, telefone e notificações só serão usados quando conectados por plugins nativos e autorizados pelo usuário.',
        ],
      ),
      SupportSection(
        heading: 'Backup',
        body: [
          'Ao exportar um backup, o arquivo passa a ser responsabilidade de quem o compartilha ou armazena.',
        ],
      ),
    ],
  );

  static const _privacyEn = SupportContent(
    title: 'Privacy',
    sections: [
      SupportSection(
        heading: 'Local-first',
        body: [
          'TalkToYou is designed to work with local data.',
          'Cards, preferences, images and audio remain on the device until a caregiver exports a backup.',
        ],
      ),
      SupportSection(
        heading: 'Permissions',
        body: [
          'Features such as camera, microphone, files, phone and notifications will only be used when native plugins are connected and authorized by the user.',
        ],
      ),
      SupportSection(
        heading: 'Backup',
        body: [
          'After exporting a backup, the file is under the responsibility of whoever stores or shares it.',
        ],
      ),
    ],
  );

  static const _privacyEs = SupportContent(
    title: 'Privacidad',
    sections: [
      SupportSection(
        heading: 'Local-first',
        body: [
          'TalkToYou está diseñado para funcionar con datos locales.',
          'Tarjetas, preferencias, imágenes y audios permanecen en el dispositivo hasta que el cuidador exporte una copia.',
        ],
      ),
      SupportSection(
        heading: 'Permisos',
        body: [
          'Recursos como cámara, micrófono, archivos, teléfono y notificaciones solo se usarán cuando se conecten plugins nativos y el usuario los autorice.',
        ],
      ),
      SupportSection(
        heading: 'Copia de seguridad',
        body: [
          'Después de exportar una copia, el archivo queda bajo responsabilidad de quien lo almacena o comparte.',
        ],
      ),
    ],
  );

  static const _donationPt = SupportContent(
    title: 'Apoiar o projeto',
    sections: [
      SupportSection(
        heading: 'Nossa jornada juntos',
        body: [
          'TalkToYou é um projeto acadêmico e social para comunicação alternativa e aumentativa.',
          'Seu apoio ajuda na manutenção e evolução do aplicativo.',
        ],
      ),
    ],
  );

  static const _donationEn = SupportContent(
    title: 'Support the project',
    sections: [
      SupportSection(
        heading: 'Our journey together',
        body: [
          'TalkToYou is an academic and social project for augmentative and alternative communication.',
          'Your support helps maintain and evolve the app.',
        ],
      ),
    ],
  );

  static const _donationEs = SupportContent(
    title: 'Apoyar el proyecto',
    sections: [
      SupportSection(
        heading: 'Nuestro camino juntos',
        body: [
          'TalkToYou es un proyecto académico y social de comunicación aumentativa y alternativa.',
          'Su apoyo ayuda a mantener y evolucionar la aplicación.',
        ],
      ),
    ],
  );
}
