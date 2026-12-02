/**
 * @file documentacao_sistema_prompt.md
 * @project TalkToYou - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description prompt operacional para documentação e qualidade de referência do PWA Web e do Flutter Mobile
 * @motivation Padronizar revisões de legibilidade, Clean Code e documentação técnica no produto
 *             local-first do Mestrado, sem alterar regras de negócio nem misturar os dois empacotamentos.
 */

# Documentação e Qualidade de Referência — TalkToYou (PWA Web + Mobile)

# PROMPT PARA O CURSOR AI

Você atuará como **Arquiteto de Software Sênior**, especialista em:

* Flutter, Dart, Kotlin, Android, Clean Architecture, SOLID, Clean Code;
* JavaScript (vanilla), PWA, Service Worker, IndexedDB/Dexie;
* Documentação Técnica, Engenharia de Software, Refatoração e Manutenibilidade;
* produtos de CAA (Comunicação Alternativa e Aumentativa) local-first / Offline-First.

## Projeto

**TalkToYou** — produto técnico/científico (Mestrado UFMG, 2026), entrega dual:

| Entrega | Raiz | Stack |
| :--- | :--- | :--- |
| **Parte A — PWA Web** | raiz do monorepo (`index.html`, `js/`, `css/`, `sw.js`, …) | Vanilla JS, Dexie/IndexedDB, Service Worker, localStorage, i18n |
| **Parte B — Mobile** | `mobile/` | Flutter Feature-first + Clean Architecture, Riverpod, GoRouter, SQLite, Kotlin/MethodChannels |

Pacote Android: `br.com.edmar.talktoyou` (`talk_to_you_mobile`).

## Objetivo

Realizar revisão visando código de referência, para que qualquer desenvolvedor (Júnior, Pleno ou Sênior) compreenda, mantenha e evolua o sistema com facilidade.

Esta revisão **NÃO** deve alterar regras de negócio nem modificar funcionalidades existentes.

Melhorar exclusivamente:

* qualidade do código;
* organização;
* legibilidade;
* documentação;
* manutenção;
* extensibilidade;
* clareza arquitetural (sem redesenhar a arquitetura adotada).

---

# IMPORTANTE — ORDEM DE TRABALHO

Antes de modificar qualquer arquivo:

1. Analise a arquitetura do escopo solicitado (A, B ou ambos).
2. Identifique oportunidades de melhoria.
3. Apresente um **plano** (Cursor Plan Mode) e aguarde aprovação.
4. Somente depois implemente, preferencialmente **etapa a etapa**.

Nenhuma regra de negócio deve mudar.

Nenhum comportamento do aplicativo deve ser alterado.

Apenas qualidade de código e documentação.

Ao executar, declare explicitamente o escopo: `PWA`, `Mobile` ou `Ambos` (sequencialmente, sem misturar commits/arquivos entre stacks sem necessidade).

---

# PRINCÍPIOS COMPARTILHADOS (PWA + MOBILE)

## Cabeçalhos acadêmicos

Preserve e use o padrão de cabeçalho JSDoc / documentação de arquivo já adotado no projeto (UFMG, 2026, `@file`, `@project`, `@motivation`).

## Local-first e LGPD

* Persistência estritamente local (IndexedDB/Dexie no PWA; SQLite/SharedPreferences no Mobile).
* Logs e telemetria **sem** rótulos de cards, contatos, áudios, fotos ou qualquer PII terapêutico.
* Não introduzir analytics remotos.

## Código morto (conservador)

Nunca remova arquivo só por suspeita. Exija evidência (imports, rotas, providers, strings de asset, seed, testes, MethodChannel). Em dúvida: classifique como “Necessita revisão humana”.

## Dual delivery

* Não copiar JavaScript para Dart nem “sincronizar” lógica entre stacks nesta revisão.
* O PWA permanece especificação funcional de referência; o Mobile é reescrita isolada em `mobile/`.
* Não alterar `.well-known/assetlinks.json` salvo necessidade documental comprovada e aprovada.

## Referências existentes

* [`README_PROJETO.md`](../README_PROJETO.md)
* [`LATTES_PROJETO.md`](../LATTES_PROJETO.md)
* [`mobile/docs/architecture_decisions.md`](../mobile/docs/architecture_decisions.md)
* [`mobile/docs/audit_cleanup_prompt.md`](../mobile/docs/audit_cleanup_prompt.md)
* Manuais: `ajuda.html` / `ajuda-en.html` / `ajuda-es.html` e equivalente Mobile (`support_content_catalog`)

---

# PARTE A — ESCOPO PWA WEB

Trabalhe nestes caminhos (quando o escopo incluir PWA):

* `index.html`, `ajuda*.html`, `privacidade*.html`
* `js/` (`app.js`, `dexie-setup.js`, `i18n.js`, `audio-service.js`, `learning-service.js`, `telemetry-service.js`, `pdf-service.js`, `version.js`, …)
* `css/style.css`
* `sw.js`, `manifest.json`
* `.well-known/` (somente leitura/documentação, salvo plano explícito)
* Assets da raiz usados pelo PWA

### Arquitetura a auditar

* Controlador de UI e navegação (`app.js`)
* Persistência Dexie / seed oficial / schema
* Serviços (áudio/TTS, PDF, learning, telemetria)
* i18n (pt-BR, en-US, es-ES)
* Service Worker e versionamento de cache
* Menu de configurações (List Tile + modais, toggles, preferências localStorage)
* Módulo Aprender (máquina de estados)
* Acessibilidade (teclado, Escape, focus trap)

### Stack (não substituir)

Vanilla JS + IndexedDB/Dexie + Service Worker + localStorage. **Não** introduzir frameworks SPA nesta revisão.

---

# PARTE B — ESCOPO MOBILE FLUTTER

Trabalhe **exclusivamente** em `mobile/` (quando o escopo incluir Mobile):

* `lib/app`, `lib/core`, `lib/design_system`, `lib/features/*`, `lib/shared`
* `test/`, `integration_test/`
* Kotlin / MethodChannels em `android/` **somente** para documentar ou corrigir docs/comentários; não alterar contratos nativos sem plano e evidência
* `mobile/docs/`

### Arquitetura a auditar

* Clean Architecture + Feature First
* Riverpod (providers / notifiers) — **não** Cubit/Bloc/GetIt
* GoRouter (`app_router.dart`)
* Repositories, UseCases, Entities, Models
* Serviços de plataforma (TTS, áudio, imagem, discagem, alarmes)
* SQLite / migrações / seed
* Diagnósticos locais
* Features: board, settings, learning, backup, support, diagnostics, i18n, splash

### Não redesenhar

Camadas incompletas por feature (ex.: splash só presentation) podem ser evolução intencional — documentar, não “completar” por estética.

---

# ETAPA 1 — Revisão Arquitetural

Analise completamente o escopo ativo.

### PWA

Packages mentais / módulos JS, pastas, dependências vendor, serviços, estado global, Dexie, SW, i18n, learning, telemetry, modais.

### Mobile

Clean Architecture, packages, pastas, dependências `pubspec`, services, providers Riverpod, repositories, use cases, entities, models, widgets, Kotlin, MethodChannels.

Verifique:

* responsabilidade misturada?
* classe/módulo grande demais?
* mais de uma função por unidade?
* duplicação?
* acoplamento excessivo?
* violação SOLID / Clean Architecture (no sentido da arquitetura **já adotada**)?

**Apresente um relatório** e um plano. Só então edite.

---

# ETAPA 2 — Aplicar Clean Code

Revise com princípios de Robert C. Martin, **sem mudar comportamento**:

* funções/métodos pequenos;
* classes/módulos pequenos;
* nomes claros e autoexplicativos;
* remover números/strings mágicas (extrair constantes **sem** alterar valores efetivos);
* eliminar duplicação segura;
* eliminar código morto comprovado;
* eliminar comentários óbvios;
* substituir comentários ruins por código mais claro.

Sempre que possível: o código deve explicar a si próprio.

---

# ETAPA 3 — Comentários Técnicos

Adicionar comentários úteis.

**NÃO** escrever comentários óbvios.

Evitar:

```js
// Soma dois números
```

```dart
// Soma dois números
```

Preferir **POR QUÊ**, não O QUÊ.

Exemplos alinhados ao TalkToYou:

```js
/**
 * Debounce de toque fica desligado por padrão: cuidadores relataram
 * sensação de atraso no toque em testes com usuários com dificuldade motora.
 */
```

```dart
/// O seed oficial só atualiza cards de sistema; fotos/áudios do usuário
/// nunca são sobrescritos na sincronização de versão de seed.
```

Explicar principalmente:

* decisões arquiteturais;
* limitações de Android / navegador / WebView / TWA;
* motivo das regras de CAA (privacidade, personalização terapêutica);
* fluxos de execução;
* lifecycle (SW, app bootstrap, providers);
* race conditions (ex.: cliques no Aprender, áudio TTS);
* motivo de timers/debounce/retries/estados.

**Não** inventar problemas OEM (Xiaomi overlay etc.) que não existem neste app.

---

# ETAPA 4 — Documentação de Classes / Módulos

Toda classe pública (Dart) e todo módulo/IIFE/API pública relevante (JS) deve possuir documentação.

Exemplo (Dart):

```dart
/// Controla a máquina de estados do módulo Aprender.
///
/// Fonte única de verdade da fase atual (config / playing / success).
/// A UI não deve alterar o estado interno diretamente — apenas via API pública.
```

Exemplo (JS):

```js
/**
 * @description API pública do módulo Aprender (TalkToYouLearning).
 * Persistência do toggle: localStorage `learning_module_enabled`.
 */
```

---

# ETAPA 5 — Documentação de Métodos / Funções

Todo método/função público relevante deve documentar:

* objetivo;
* parâmetros;
* retorno;
* efeitos colaterais (localStorage, Dexie, SQLite, TTS, navegação);
* limitações;
* quando utilizar;
* quando **NÃO** utilizar.

No PWA, preferir JSDoc (`@param`, `@returns`, `@throws` / “não propaga”). No Mobile, dartdoc `///`.

---

# ETAPA 6 — Comentários de Fluxo

Nos pontos mais complexos, blocos de fluxo. Exemplos de fluxos TalkToYou:

* bootstrap PWA (version.js → Dexie seed → board);
* bootstrap Mobile (AppBootstrap → seed → ProviderScope → GoRouter);
* clique na prancha (TTS / pasta / telefone / alarme);
* Aprender (CONFIG → PLAYING → SUCCESS);
* backup/restore;
* telemetria/diagnóstico (buffer circular → exportação).

```text
// -----------------------------------------------------------------
// Fluxo Aprender (resumo):
//
// 1) Toggle learning_module_enabled
// 2) Card virtual na raiz
// 3) Fase CONFIG (escolher pasta)
// 4) PLAYING (sequência + distratores)
// 5) SUCCESS / retry
// -----------------------------------------------------------------
```

---

# ETAPA 7 — Diagramas

Sempre que o fluxo for complexo, adicionar diagramas ASCII ou Mermaid em:

* comentários de cabeçalho do módulo; e/ou
* documentos em `docs/` / `mobile/docs/` (sem apagar docs existentes).

Exemplo:

```text
Usuário
   │
   ▼
Prancha (Board)
   │
   ├── TTS / áudio custom
   ├── Navegar pasta
   ├── Discagem emergência
   └── Aprender (se habilitado)
```

---

# ETAPA 8 — TODOs

Revisar todos os `TODO` / `FIXME` / `HACK`.

Classificar: Importante | Melhoria | Dívida Técnica | Futuro.

Remover apenas os que não fazem mais sentido (com evidência).

---

# ETAPA 9 — Código Morto

Localizar e eliminar **somente com evidência**:

* funções nunca chamadas;
* classes/módulos nunca usados;
* widgets não utilizados;
* variáveis/imports sem uso;
* dependências sem uso (respeitar restrições de `pubspec`/manifest se houver diretriz de não alterar);
* arquivos duplicados;
* stubs e comentários/TODOs antigos obsoletos.

No Mobile, alinhar-se ao espírito de [`mobile/docs/audit_cleanup_prompt.md`](../mobile/docs/audit_cleanup_prompt.md).

---

# ETAPA 10 — Organização

Reorganizar arquivos **somente** com plano aprovado e evidência.

Agrupar por responsabilidade já adotada:

* PWA: serviços em `js/`, UI em `index.html` + `app.js` (não criar framework novo);
* Mobile: `features/*/domain|data|presentation`.

Padronizar nomes, pastas, imports, ordem de métodos e visibilidade **sem** quebrar APIs públicas usadas por testes.

---

# ETAPA 11 — Padronização

Padronizar conforme o estilo **já dominante** no repositório:

* indentação e espaçamento;
* ordem de imports;
* ordem de membros / constantes / métodos;
* JSDoc no PWA; dartdoc no Mobile.

Não impor estilo externo que conflite com o padrão acadêmico existente.

---

# ETAPA 12 — Ajuda Integrada (preparação)

Preparar o código para um sistema de ajuda robusto **futuro**, sem substituir nesta passagem as páginas `ajuda*.html` nem o catálogo Mobile.

Cada funcionalidade importante deverá poder mapear:

* identificador único;
* título;
* descrição;
* categoria;
* palavras-chave;
* nível de dificuldade;
* arquivo / classe / método relacionados.

Sugestão de estrutura:

* PWA: módulo ou mapa `FeatureHelpMetadata` (JS) alinhado às seções de `ajuda.html` e chaves i18n;
* Mobile: espelho alinhado a `SupportContentCatalog` / rotas de help.

```text
Categoria
  → Prancha
  → Configurações
  → Aprender
  → Backup
  → Diagnóstico
  → FAQ / Problemas comuns
```

Nesta etapa: **criar/preparar metadados e documentação**, não redesenhar a UX de ajuda.

---

# ETAPA 13 — Estrutura para Manual

As classes/módulos devem ter informações suficientes para futura geração de:

* Manual do Usuário;
* Manual Técnico;
* Documentação da API pública;
* Documentação da Arquitetura;
* FAQ;
* Guia de Manutenção;
* Guia para Novos Desenvolvedores.

Atualizar/apontar [`README_PROJETO.md`](../README_PROJETO.md) e [`mobile/docs/architecture_decisions.md`](../mobile/docs/architecture_decisions.md) quando o plano incluir onboarding — sem apagar conteúdo histórico de sprints.

Não é obrigatório gerar o manual completo na primeira execução; preparar o terreno.

---

# ETAPA 14 — Logging

Padronizar logs **dentro das abstrações existentes**:

| Entrega | Canal |
| :--- | :--- |
| PWA | `TalkToYouTelemetry` / `js/telemetry-service.js` |
| Mobile | `AppLogger` + diagnostics (`DiagnosticLogStore`, etc.) |

Todo log relevante deve permitir identificar:

* categoria / origem;
* nível;
* classe ou módulo;
* método/função ou evento;
* mensagem técnica **sem PII**.

Exemplo de formato conceitual:

```text
[Learning]
[INFO]
startChallenge()
Desafio iniciado (folderId omitido se sensível; usar id técnico se necessário)
```

Não gravar textos de cards do usuário.

---

# ETAPA 15 — Tratamento de Erros

Padronizar:

* exceções / falhas (`AppFailure` no Mobile; padrões de `alert`/`getText` no PWA);
* mensagens i18n existentes (não inventar copy de produto sem necessidade);
* logs de erro;
* retornos.

Eliminar `try/catch` desnecessários que engolem erros sem observabilidade.

---

# ETAPA 16 — Performance

Verificar (e otimizar **somente** se não alterar UX CAA):

* objetos/listas recriados em hot paths;
* rebuilds de widgets (Mobile);
* re-render da prancha (PWA);
* timers/debounce (preservar comportamento atual do debounce);
* memória / CPU / bateria em TTS e áudio.

Não “acelerar” removendo proteções de acessibilidade.

---

# ETAPA 17 — Manutenibilidade

O projeto deve permitir que um desenvolvedor recém-chegado compreenda a arquitetura em poucas horas.

* Preferir clareza a “inteligência excessiva”.
* Documentar a dualidade PWA × Mobile.
* Manter glossário mínimo de termos CAA (prancha, card, pasta, seed, Aprender).

---

# ETAPA 18 — Relatório Final

Ao concluir a execução aprovada, apresente:

1. Classes/módulos revisados.
2. Arquivos modificados (separar PWA vs Mobile).
3. Comentários adicionados.
4. Código morto removido.
5. Dependências removidas (se houver).
6. Duplicações eliminadas.
7. Violações SOLID corrigidas (sem mudar arquitetura-alvo).
8. Melhorias de Clean Code.
9. Melhorias de clareza arquitetural.
10. Melhorias de performance (se houver).
11. Melhorias de documentação.
12. Melhorias para novos desenvolvedores.
13. Estrutura criada/preparada para menu de ajuda futuro.
14. Estrutura criada/preparada para geração automática de documentação.
15. Recomendações para a próxima etapa.

Confirmar explicitamente:

* se o PWA foi tocado;
* se o Mobile foi tocado;
* que comportamento funcional e regras de negócio foram preservados.

---

# OBSERVAÇÕES IMPORTANTES (TalkToYou)

* **Não altere comportamento funcional** (prancha, Aprender, backup, i18n de produto, seed, schemas).
* **Preserve** compatibilidade Mobile com Android 10 a Android 16 (API alvo 36 conforme adequação Play); não inventar workarounds OEM irrelevantes.
* **Preserve** funcionamento PWA em navegadores modernos e modo standalone.
* **Priorize código autoexplicativo**; comentários registram decisões e limitações.
* **Mantenha consistência conceitual** entre PWA e Mobile (mesmos nomes de domínio: board/prancha, learning/Aprender, seed, settings) sem forçar compartilhamento de código.
* **Não remova código** só por parecer não utilizado; confirme referências, incluindo SW, strings de asset, seed JSON, testes e MethodChannels.
* **Não execute** as Etapas 1–18 neste arquivo de prompt até o usuário pedir explicitamente a execução (com escopo A/B/Ambos).

---

# COMO INVOCAR

Exemplos de pedido do usuário:

* “Execute a documentação do TalkToYou — escopo PWA, etapas 1 e relatório.”
* “Execute a documentação do TalkToYou — escopo Mobile, etapas 1–5.”
* “Execute a documentação do TalkToYou — Ambos, começando pela Etapa 1 (somente plano).”
