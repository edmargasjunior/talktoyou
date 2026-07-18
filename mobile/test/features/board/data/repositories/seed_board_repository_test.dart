/**
 * @file seed_board_repository_test.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description testes do repositório de seed da prancha
 * @motivation Validar o contrato de leitura hierárquica que será preservado na futura persistência SQLite.
 */

import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_you_mobile/core/errors/app_failure.dart';
import 'package:talk_to_you_mobile/features/board/domain/entities/board_item.dart';
import 'package:talk_to_you_mobile/features/board/domain/entities/board_item_draft.dart';
import 'package:talk_to_you_mobile/features/board/data/repositories/seed_board_repository.dart';

void main() {
  test('lista filhos diretos da raiz', () async {
    final repository = SeedBoardRepository();

    final children = await repository.getChildren(0);

    expect(children, hasLength(10));
    expect(children.first.label, 'Eu Quero');
  });

  test('busca item por id', () async {
    final repository = SeedBoardRepository();

    final item = await repository.getById(8);

    expect(item?.label, 'Emergência');
    expect(item?.composeMode, isTrue);
  });

  test('cria card com nome obrigatório e pai válido', () async {
    final repository = SeedBoardRepository();

    final created = await repository.create(
      const BoardItemDraft(
        parentId: 1,
        type: BoardItemType.card,
        label: '  Chocolate  ',
      ),
    );

    expect(created.id, greaterThan(1001));
    expect(created.label, 'Chocolate');

    final children = await repository.getChildren(1);
    expect(children.map((item) => item.label), contains('Chocolate'));
  });

  test('cria card com imagem e áudio personalizados', () async {
    final repository = SeedBoardRepository();

    final created = await repository.create(
      const BoardItemDraft(
        parentId: 1,
        type: BoardItemType.card,
        label: 'Foto',
        image: ' local://foto.png ',
        audioPath: ' local://foto.m4a ',
      ),
    );

    expect(created.image, 'local://foto.png');
    expect(created.audioPath, 'local://foto.m4a');
  });

  test('persiste alarme válido apenas para cards', () async {
    final repository = SeedBoardRepository();

    final card = await repository.create(
      const BoardItemDraft(
        parentId: 1,
        type: BoardItemType.card,
        label: 'Remédio',
        alarmTime: '7:30',
      ),
    );
    expect(card.alarmTime, '07:30');

    final folder = await repository.create(
      const BoardItemDraft(
        parentId: 0,
        type: BoardItemType.folder,
        label: 'Rotina',
        alarmTime: '08:00',
      ),
    );
    expect(folder.alarmTime, isNull);
  });

  test('bloqueia alarme com formato inválido', () async {
    final repository = SeedBoardRepository();

    expect(
      () => repository.create(
        const BoardItemDraft(
          parentId: 1,
          type: BoardItemType.card,
          label: 'Remédio',
          alarmTime: '25:99',
        ),
      ),
      throwsA(isA<AppFailure>()),
    );
  });

  test('persiste customLabels ao criar e atualizar', () async {
    final repository = SeedBoardRepository();

    final created = await repository.create(
      const BoardItemDraft(
        parentId: 1,
        type: BoardItemType.card,
        label: 'Chocolate',
        customLabels: {
          'pt-BR': 'Chocolatinho',
          'en-US': '  ',
          'es-ES': 'Chocolate dulce',
        },
      ),
    );

    expect(created.customLabels['pt-BR'], 'Chocolatinho');
    expect(created.customLabels.containsKey('en-US'), isFalse);
    expect(created.customLabels['es-ES'], 'Chocolate dulce');

    final updated = await repository.update(
      created.id,
      const BoardItemDraft(
        parentId: 1,
        type: BoardItemType.card,
        label: 'Chocolate',
        customLabels: {'en-US': 'Candy bar'},
      ),
    );

    expect(updated.customLabels['en-US'], 'Candy bar');
    expect(updated.customLabels.containsKey('pt-BR'), isFalse);
  });

  test('bloqueia criação sem nome', () async {
    final repository = SeedBoardRepository();

    expect(
      () => repository.create(
        const BoardItemDraft(
          parentId: 0,
          type: BoardItemType.card,
          label: '   ',
        ),
      ),
      throwsA(isA<AppFailure>()),
    );
  });

  test('atualiza pasta e preserva composição somente em pastas', () async {
    final repository = SeedBoardRepository();

    final updated = await repository.update(
      1,
      const BoardItemDraft(
        parentId: 0,
        type: BoardItemType.folder,
        label: 'Eu Desejo',
        composeMode: true,
      ),
    );

    expect(updated.label, 'Eu Desejo');
    expect(updated.composeMode, isTrue);
  });

  test('atualiza mídia personalizada de um card', () async {
    final repository = SeedBoardRepository();

    final updated = await repository.update(
      101,
      const BoardItemDraft(
        parentId: 1,
        type: BoardItemType.card,
        label: 'Água',
        image: 'local://agua.png',
        audioPath: 'local://agua.m4a',
      ),
    );

    expect(updated.image, 'local://agua.png');
    expect(updated.audioPath, 'local://agua.m4a');
  });

  test('cria card de emergência com telefone', () async {
    final repository = SeedBoardRepository();

    final created = await repository.create(
      const BoardItemDraft(
        parentId: 8,
        type: BoardItemType.emergencyPhone,
        label: 'Ligar vovó',
        telephone: ' +55 31 98888-7777 ',
      ),
    );

    expect(created.type, BoardItemType.emergencyPhone);
    expect(created.telephone, '+55 31 98888-7777');
  });

  test('define telefone ao converter card em emergência', () async {
    final repository = SeedBoardRepository();

    final updated = await repository.update(
      803,
      const BoardItemDraft(
        parentId: 8,
        type: BoardItemType.emergencyPhone,
        label: 'Ligar papai',
        telephone: '31 3333-3333',
      ),
    );

    expect(updated.telephone, '31 3333-3333');
  });

  test('limpa telefone quando o item deixa de ser de emergência', () async {
    final repository = SeedBoardRepository();

    final updated = await repository.update(
      802,
      const BoardItemDraft(
        parentId: 8,
        type: BoardItemType.card,
        label: 'Ligar mamãe',
        telephone: '31 3333-3333',
      ),
    );

    expect(updated.type, BoardItemType.card);
    expect(updated.telephone, isNull);
  });

  test('exclui item e descendentes recursivamente', () async {
    final repository = SeedBoardRepository();

    await repository.deleteRecursive(1);

    expect(await repository.getById(1), isNull);
    expect(await repository.getById(101), isNull);
    expect(await repository.getById(102), isNull);
  });

  test('bloqueia ciclo ao mover pasta para descendente', () async {
    final repository = SeedBoardRepository();

    expect(
      await repository.wouldCreateCycle(itemId: 1, newParentId: 101),
      isTrue,
    );

    expect(
      () => repository.update(
        1,
        const BoardItemDraft(
          parentId: 101,
          type: BoardItemType.folder,
          label: 'Eu Quero',
        ),
      ),
      throwsA(isA<AppFailure>()),
    );
  });
}
