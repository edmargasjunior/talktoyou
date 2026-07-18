/**
 * @file support_widget_test.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description testes de widget do conteúdo auxiliar e exportação imprimível
 * @motivation Validar acesso às telas de ajuda, privacidade, apoio e exportação.
 */

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_you_mobile/app/talk_to_you_app.dart';

void main() {
  testWidgets('abre ajuda pela tela de configurações', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TalkToYouApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Configurações'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Ajuda / Manual'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -80));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajuda / Manual'));
    await tester.pumpAndSettle();

    expect(find.text('Como usar a prancha'), findsOneWidget);
    expect(find.text('Backup'), findsOneWidget);
  });

  testWidgets('abre privacidade pela tela de configurações', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TalkToYouApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Configurações'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Privacidade'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -80));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Privacidade'));
    await tester.pumpAndSettle();

    expect(find.text('Local-first'), findsOneWidget);
    expect(find.text('Permissões'), findsOneWidget);
  });

  testWidgets('exportação imprimível gera prévia da prancha', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TalkToYouApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Configurações'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Exportar prancha'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -80));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exportar prancha'));
    await tester.pumpAndSettle();

    expect(find.text('Documento imprimível'), findsOneWidget);
    expect(find.textContaining('TalkToYou - Prancha'), findsOneWidget);
  });
}
