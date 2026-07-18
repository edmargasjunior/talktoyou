/**
 * @file talk_to_you_app.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description widget raiz do aplicativo mobile
 * @motivation Centralizar tema, roteamento e configuração global em uma raiz testável, desacoplada do ponto de entrada main.dart.
 */

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/i18n/presentation/providers/i18n_providers.dart';
import '../shared/domain/value_objects/language_code.dart';
import 'app_router.dart';
import 'app_theme.dart';

/// Widget raiz do TalkToYou Mobile.
///
/// Esta classe concentra apenas infraestrutura visual e navegação. Regras de
/// negócio devem ficar em `features/*/domain`, e serviços concretos devem ser
/// injetados por providers em `core` ou na feature responsável.
class TalkToYouApp extends ConsumerWidget {
  /// Cria o widget raiz do aplicativo.
  const TalkToYouApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final language = ref.watch(currentLanguageProvider);

    return MaterialApp.router(
      title: 'TalkToYou',
      debugShowCheckedModeBanner: false,
      theme: TalkToYouAppTheme.light(),
      themeMode: ThemeMode.light,
      locale: language.locale,
      supportedLocales: LanguageCode.values.map((code) => code.locale).toList(),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
    );
  }
}
