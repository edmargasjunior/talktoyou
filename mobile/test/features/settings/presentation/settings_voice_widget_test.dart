/**
 * @file settings_voice_widget_test.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description teste de widget da seção de voz nas configurações
 * @motivation Garantir que os controles de voz estão disponíveis para o cuidador.
 */

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_you_mobile/features/settings/presentation/settings_screen.dart';

void main() {
  testWidgets('exibe controles de voz preferida', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          localizationsDelegates: [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: [Locale('pt', 'BR')],
          home: SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Voz'),
      200,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.text('Voz'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Voz preferida'), findsOneWidget);
    expect(find.text('Testar voz'), findsOneWidget);
    expect(find.byType(Slider), findsNWidgets(2));
  });
}
