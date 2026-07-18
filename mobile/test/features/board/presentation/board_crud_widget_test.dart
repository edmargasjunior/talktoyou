/**
 * @file board_crud_widget_test.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description testes de widget do CRUD estrutural
 * @motivation Validar fluxo mínimo de gerenciamento e criação de item pela UI.
 */

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_you_mobile/app/talk_to_you_app.dart';

void main() {
  testWidgets('abre gerenciamento e cria card na raiz', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TalkToYouApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Gerenciar itens'));
    await tester.pumpAndSettle();

    expect(find.text('Gerenciar itens'), findsOneWidget);

    await tester.tap(find.byTooltip('Novo item'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nome'),
      'Meu Card',
    );
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Meu Card'),
      300,
      scrollable: find.byType(Scrollable).last,
    );

    expect(find.text('Meu Card'), findsOneWidget);
  });

  testWidgets('valida nome obrigatório no editor', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TalkToYouApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Gerenciar itens'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Novo item'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(find.text('O nome do item é obrigatório.'), findsOneWidget);
  });

  testWidgets('editor exibe controles de mídia personalizada', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TalkToYouApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Gerenciar itens'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Novo item'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Câmera'),
      200,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.text('Mídia personalizada'), findsOneWidget);
    expect(find.text('Câmera'), findsOneWidget);
  });

  testWidgets('editor exibe campo de alarme para cards', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TalkToYouApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Gerenciar itens'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Novo item'));
    await tester.pumpAndSettle();

    expect(
      find.widgetWithText(TextFormField, 'Alarme (HH:mm)'),
      findsOneWidget,
    );
  });

  testWidgets('editor valida formato de alarme inválido', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TalkToYouApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Gerenciar itens'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Novo item'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nome'),
      'Remédio',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Alarme (HH:mm)'),
      '99:99',
    );
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(find.text('Use o formato HH:mm (24h), ex.: 07:30.'), findsOneWidget);
  });
}
