/**
 * @file bootstrap_app.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description raiz que exibe splash durante o bootstrap nativo
 * @motivation Reproduzir o ciclo de vida do PWA: splash visível até o banco local estar pronto.
 */

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/bootstrap/app_bootstrap.dart';
import '../core/logging/debug_app_logger.dart';
import '../core/logging/logging_providers.dart';
import '../features/board/presentation/providers/board_providers.dart';
import '../features/board/presentation/providers/media_providers.dart';
import '../features/board/presentation/providers/speech_providers.dart';
import '../features/settings/presentation/providers/settings_providers.dart';
import '../features/splash/presentation/splash_screen.dart';
import 'app_theme.dart';
import 'bootstrap_error_app.dart';
import 'talk_to_you_app.dart';

/// Widget raiz que coordena splash, bootstrap e app principal.
class BootstrapApp extends StatefulWidget {
  /// Cria a raiz de inicialização.
  const BootstrapApp({super.key});

  @override
  State<BootstrapApp> createState() => _BootstrapAppState();
}

class _BootstrapAppState extends State<BootstrapApp> {
  AppBootstrapResult? _bootstrapResult;
  Object? _bootstrapError;
  bool _showMainApp = false;

  @override
  void initState() {
    super.initState();
    _startBootstrap();
  }

  Future<void> _startBootstrap() async {
    try {
      final result = await runAppBootstrap();
      if (!mounted) {
        return;
      }
      setState(() => _bootstrapResult = result);
    } catch (error, stackTrace) {
      DebugAppLogger().error('bootstrap.failed', error, stackTrace);
      if (!mounted) {
        return;
      }
      setState(() => _bootstrapError = error);
    }
  }

  void _openMainApp() {
    if (_bootstrapResult == null || !mounted) {
      return;
    }
    setState(() => _showMainApp = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_bootstrapError != null) {
      return const BootstrapErrorApp();
    }

    if (_showMainApp && _bootstrapResult != null) {
      final bootstrap = _bootstrapResult!;
      return ProviderScope(
        overrides: [
          appLoggerProvider.overrideWithValue(bootstrap.logger),
          boardRepositoryProvider.overrideWithValue(bootstrap.boardRepository),
          preferencesRepositoryProvider.overrideWithValue(
            bootstrap.preferencesRepository,
          ),
          speechServiceProvider.overrideWithValue(bootstrap.speechService),
          customAudioServiceProvider.overrideWithValue(
            bootstrap.customAudioService,
          ),
          imageMediaServiceProvider.overrideWithValue(
            bootstrap.imageMediaService,
          ),
        ],
        child: const TalkToYouApp(),
      );
    }

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: TalkToYouAppTheme.light(),
      themeMode: ThemeMode.light,
      home: SplashScreen(
        bootstrapComplete: _bootstrapResult != null,
        onFinished: _openMainApp,
      ),
    );
  }
}
