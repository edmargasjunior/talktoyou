/**
 * @file app_router.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description configuração de navegação declarativa do app mobile
 * @motivation Substituir navegação imperativa do PWA por rotas testáveis e preparadas para crescimento por features.
 */

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/backup/presentation/backup_screen.dart';
import '../features/board/presentation/board_item_editor_screen.dart';
import '../features/board/presentation/board_screen.dart';
import '../features/board/presentation/manage_board_screen.dart';
import '../features/learning/presentation/learning_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/splash/presentation/splash_screen.dart';
import '../features/support/presentation/board_print_export_screen.dart';
import '../features/support/presentation/support_content_screen.dart';

/// Provider de roteamento do aplicativo.
///
/// GoRouter foi escolhido por oferecer navegação declarativa, deep links e
/// composição simples com Riverpod.
final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: TalkToYouRoutes.board,
    routes: [
      GoRoute(
        path: TalkToYouRoutes.board,
        name: TalkToYouRouteNames.board,
        builder: (context, state) => const BoardScreen(),
      ),
      GoRoute(
        path: TalkToYouRoutes.settings,
        name: TalkToYouRouteNames.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: TalkToYouRoutes.backup,
        name: TalkToYouRouteNames.backup,
        builder: (context, state) => const BackupScreen(),
      ),
      GoRoute(
        path: TalkToYouRoutes.help,
        name: TalkToYouRouteNames.help,
        builder: (context, state) =>
            const SupportContentScreen(kind: SupportContentKind.help),
      ),
      GoRoute(
        path: TalkToYouRoutes.privacy,
        name: TalkToYouRouteNames.privacy,
        builder: (context, state) =>
            const SupportContentScreen(kind: SupportContentKind.privacy),
      ),
      GoRoute(
        path: TalkToYouRoutes.donation,
        name: TalkToYouRouteNames.donation,
        builder: (context, state) =>
            const SupportContentScreen(kind: SupportContentKind.donation),
      ),
      GoRoute(
        path: TalkToYouRoutes.printExport,
        name: TalkToYouRouteNames.printExport,
        builder: (context, state) => const BoardPrintExportScreen(),
      ),
      GoRoute(
        path: TalkToYouRoutes.learning,
        name: TalkToYouRouteNames.learning,
        builder: (context, state) => const LearningScreen(),
      ),
      GoRoute(
        path: TalkToYouRoutes.manage,
        name: TalkToYouRouteNames.manage,
        builder: (context, state) => const ManageBoardScreen(),
      ),
      GoRoute(
        path: TalkToYouRoutes.editor,
        name: TalkToYouRouteNames.editor,
        builder: (context, state) => const BoardItemEditorScreen(),
      ),
      GoRoute(
        path: '${TalkToYouRoutes.editor}/:itemId',
        name: TalkToYouRouteNames.editItem,
        builder: (context, state) {
          final itemId = int.tryParse(state.pathParameters['itemId'] ?? '');
          return BoardItemEditorScreen(itemId: itemId);
        },
      ),
      GoRoute(
        path: TalkToYouRoutes.splash,
        name: TalkToYouRouteNames.splash,
        builder: (context, state) => SplashScreen(
          bootstrapComplete: true,
          onFinished: () => context.go(TalkToYouRoutes.board),
        ),
      ),
    ],
  );
});

/// Caminhos estáveis usados pelo roteador.
abstract final class TalkToYouRoutes {
  /// Rota principal da prancha.
  static const board = '/';

  /// Rota de configurações de acessibilidade.
  static const settings = '/settings';

  /// Rota de backup, restauração e limpeza.
  static const backup = '/backup';

  /// Rota de ajuda/manual.
  static const help = '/help';

  /// Rota de privacidade.
  static const privacy = '/privacy';

  /// Rota de apoio/PIX.
  static const donation = '/donation';

  /// Rota de exportação imprimível/PDF.
  static const printExport = '/print-export';

  /// Rota do módulo Aprender.
  static const learning = '/learning';

  /// Rota de gerenciamento de itens.
  static const manage = '/manage';

  /// Rota de criação/edição de item.
  static const editor = '/editor';

  /// Rota técnica de validação da fundação mobile.
  static const splash = '/splash';
}

/// Nomes estáveis de rotas para navegação sem strings soltas.
abstract final class TalkToYouRouteNames {
  /// Nome da rota da prancha.
  static const board = 'board';

  /// Nome da rota de configurações.
  static const settings = 'settings';

  /// Nome da rota de backup.
  static const backup = 'backup';

  /// Nome da rota de ajuda.
  static const help = 'help';

  /// Nome da rota de privacidade.
  static const privacy = 'privacy';

  /// Nome da rota de apoio.
  static const donation = 'donation';

  /// Nome da rota de exportação imprimível.
  static const printExport = 'printExport';

  /// Nome da rota do módulo Aprender.
  static const learning = 'learning';

  /// Nome da rota de gerenciamento.
  static const manage = 'manage';

  /// Nome da rota de criação.
  static const editor = 'editor';

  /// Nome da rota de edição.
  static const editItem = 'editItem';

  /// Nome da rota inicial.
  static const splash = 'splash';
}
