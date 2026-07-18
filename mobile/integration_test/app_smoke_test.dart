/**
 * @file app_smoke_test.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description teste de integração mínimo da prancha mobile
 * @motivation Validar que o app inicial sobe com a árvore real de providers, tema, roteamento e seed oficial.
 */

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:talk_to_you_mobile/app/talk_to_you_app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('abre a prancha da Sprint 2', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TalkToYouApp()));
    await tester.pumpAndSettle();

    expect(find.text('Início'), findsOneWidget);
    expect(find.text('EMERGÊNCIA'), findsOneWidget);
  });

  testWidgets('compõe e fala uma frase ao tocar um card', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TalkToYouApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('EU QUERO'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('ÁGUA'));
    await tester.pumpAndSettle();

    expect(find.text('Eu Quero Água'), findsOneWidget);
  });

  testWidgets('abre gerenciamento e valida editor estrutural', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TalkToYouApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Gerenciar itens'));
    await tester.pumpAndSettle();

    expect(find.text('Gerenciar itens'), findsOneWidget);

    await tester.tap(find.byTooltip('Novo item'));
    await tester.pumpAndSettle();

    expect(find.text('Novo item'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Nome'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Personalização por idioma'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Personalização por idioma'), findsOneWidget);
  });

  testWidgets('card de emergência sem número avisa o usuário', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TalkToYouApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('EMERGÊNCIA'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('LIGAR MAMÃE'));
    await tester.pumpAndSettle();

    expect(
      find.text('Ligar mamãe: telefone ainda não configurado.'),
      findsOneWidget,
    );
  });

  testWidgets('abre configurações e exibe controles de voz', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TalkToYouApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Configurações'));
    await tester.pumpAndSettle();

    expect(find.text('Voz'), findsOneWidget);
    expect(find.text('Testar voz'), findsOneWidget);
    expect(find.text('Idioma do aplicativo'), findsOneWidget);
  });

  testWidgets('troca idioma para inglês e atualiza cards oficiais', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: TalkToYouApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Configurações'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('EMERGENCY'), findsOneWidget);
  });

  testWidgets('abre backup e exporta JSON v3', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TalkToYouApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Configurações'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Backup e restauração'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Backup e restauração'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Exportar JSON v3'));
    await tester.pumpAndSettle();

    expect(find.text('JSON exportado'), findsOneWidget);
    expect(find.textContaining('"version": 3'), findsOneWidget);
  });

  testWidgets('abre ajuda e exportação imprimível', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TalkToYouApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Configurações'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Ajuda / Manual'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Ajuda / Manual'));
    await tester.pumpAndSettle();

    expect(find.text('Como usar a prancha'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Exportar prancha'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Exportar prancha'));
    await tester.pumpAndSettle();

    expect(find.text('Documento imprimível'), findsOneWidget);
    expect(find.textContaining('TalkToYou - Prancha'), findsOneWidget);
  });

  testWidgets('abre Aprender e inicia desafio', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TalkToYouApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Configurações'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Aprender'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Aprender'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eu Quero').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Iniciar jogo'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Monte a frase:'), findsOneWidget);
    expect(find.textContaining('Progresso:'), findsOneWidget);
  });
}
