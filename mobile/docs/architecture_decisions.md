# TalkToYou Mobile — Decisões Arquiteturais

## Contexto

O aplicativo mobile é uma reescrita em Flutter do PWA TalkToYou. O projeto web
continua sendo a especificação funcional oficial, mas nenhum código JavaScript
será copiado para Dart.

## Decisões da Sprint 1

### 1. Projeto isolado

O app Flutter foi criado em `mobile/`, preservando integralmente o projeto web.

Motivo: permitir evolução mobile sem risco de regressão no PWA e manter
comparação funcional clara durante a migração.

### 2. Clean Architecture + Feature First

Estrutura adotada:

```text
lib/
  app/
  core/
  design_system/
  features/
  shared/
```

Cada feature deve conter `domain`, `data` e `presentation` conforme necessidade.

Motivo: reduzir acoplamento, facilitar testes e permitir implementar uma Sprint
por vez.

### 3. Gerenciamento de estado e DI

Escolha: Riverpod.

Motivo: fornece injeção de dependência e estado de forma testável, sem depender
de contexto visual para acessar serviços.

### 4. Navegação

Escolha: GoRouter.

Motivo: navegação declarativa, rotas nomeadas, suporte futuro a deep links e
boa composição com Riverpod.

### 5. Persistência local

Estratégia definitiva: banco local SQLite com migrações versionadas, acessado
por repositórios e contratos de domínio.

Decisão operacional da Sprint 1: não conectar ainda plugin nativo de banco.

Motivo: ao adicionar `sqflite` e `path_provider`, o ambiente Windows retornou
bloqueio de symlink/Developer Mode. Para manter a Sprint 1 compilável e
testável, a persistência foi registrada por contratos (`LocalDatabase`,
`DatabaseMigration`, `BoardRepository`) e schema canônico. A implementação
concreta será adicionada quando o ambiente aceitar plugins nativos.

### 6. Material Design 3

O app usa `ThemeData(useMaterial3: true)` com semente azul alinhada à identidade
funcional do PWA, mas sem copiar sua interface.

Motivo: criar experiência mobile moderna, acessível e consistente.

### 7. Convenções

- Arquivos: `snake_case.dart`.
- Classes, enums e widgets: `PascalCase`.
- Providers: sufixo `Provider`.
- Repositórios de domínio: `domain/repositories`.
- Casos de uso: `domain/usecases`.
- Widgets: `presentation`.
- Contratos globais: `core`.
- Value objects compartilhados: `shared/domain/value_objects`.

### 8. Documentação de código

Todos os arquivos criados seguem cabeçalho compatível com o padrão do PWA:
`@file`, `@project`, `@author`, `@institution`, `@year`, `@description` e
`@motivation`.

Classes e métodos públicos recebem documentação Dart.

