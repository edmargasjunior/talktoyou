# TalkToYou — Engenharia Reversa e Plano de Migração Mobile

> Documento de trabalho para reescrita do TalkToYou Web/PWA em Flutter.
> O projeto web é tratado como especificação funcional oficial. Nenhuma etapa
> deste documento autoriza copiar código JavaScript para Dart.

## 1. Escopo desta entrega

Esta entrega cobre as fases iniciais solicitadas:

- Fase 1: engenharia reversa do sistema web existente.
- Fase 2: documentação funcional, técnica e de riscos.
- Fase 3: arquitetura mobile proposta.
- Fase 4: Product Backlog e Sprints.

As fases de criação do projeto Flutter e desenvolvimento por Sprint foram
autorizadas. O app nativo vive em `mobile/` e evolui em paralelo ao PWA.

## 2. Inventário do sistema web

Arquivos analisados:

- Aplicação: `index.html`, `css/style.css`.
- JavaScript interno: `js/app.js`, `js/dexie-setup.js`, `js/audio-service.js`, `js/pdf-service.js`, `js/i18n.js`, `js/learning-service.js`, `js/version.js`, `sw.js`.
- Bibliotecas locais: `js/vendor/dexie.min.js`, `js/vendor/jspdf.umd.min.js`.
- Configurações: `manifest.json`, `.well-known/assetlinks.json`.
- Documentação/legal: `ajuda.html`, `ajuda-en.html`, `ajuda-es.html`, `privacidade.html`, `privacidade-en.html`, `privacidade-es.html`.
- Assets: `assets/icons/icon-192.png`, `assets/icons/icon-512.png`, `assets/icons/gemini-svg.svg`.
- App nativo: `mobile/` (Flutter, SQLite, seed exportado em `mobile/assets/seed/official_seed.json`).

**Verificação (jul/2026):** `js/vendor/dexie.min.js` está presente no repositório (~81 KB, versionado no Git). `index.html` e `sw.js` referenciam o caminho correto. O alerta inicial de “arquivo ausente” foi um falso positivo da auditoria original.

## 3. Visão geral funcional

TalkToYou é um PWA de Comunicação Alternativa e Aumentativa (CAA), local-first,
voltado a usuários com restrições severas de fala e seus cuidadores. O sistema
oferece uma prancha personalizável de cards e pastas, fala por síntese de voz,
áudio gravado, alarmes, backup/importação, impressão em PDF, internacionalização
e um módulo de aprendizagem.

O fluxo principal é:

1. O usuário abre a prancha.
2. O cuidador ou usuário navega entre pastas.
3. O toque em um card fala o rótulo do card ou a frase composta por pasta + card.
4. O cuidador pode personalizar cards, imagens, áudios, alarmes e organização.
5. Os dados ficam no aparelho e podem ser exportados/importados por JSON.

## 4. Módulos e responsabilidades

| Módulo | Responsabilidade | Observações |
| --- | --- | --- |
| `index.html` | Estrutura da SPA, modais, menu, prancha, overlay de alarme | Sem lógica inline relevante; IDs conectam o JS |
| `css/style.css` | Layout, cards, modais, menu, splash, acessibilidade visual, módulo Aprender | Usa variáveis CSS, grid responsivo e redução de movimento |
| `js/version.js` | Versões de app, cache, seed e schema | Expõe `window.TalkToYouVersion` e `self.TalkToYouVersion` |
| `js/dexie-setup.js` | IndexedDB, seed oficial, placeholders, ícones, sincronização | Fonte principal dos dados oficiais |
| `js/app.js` | Orquestração da UI, CRUD, navegação, backup, i18n, aprendizado | Módulo mais acoplado do sistema |
| `js/audio-service.js` | TTS, gravação, áudio customizado e alarmes | Depende de Web Speech API, MediaRecorder e Dexie |
| `js/i18n.js` | Traduções de UI e cards oficiais | pt-BR, en-US, es-ES |
| `js/learning-service.js` | Máquina de estados do módulo Aprender | Usa adapter injetado pelo `app.js` |
| `js/pdf-service.js` | Exportação da prancha para PDF | Depende de jsPDF e canvas para SVG |
| `sw.js` | Cache PWA e funcionamento offline | Estratégia network-first |
| `manifest.json` | Instalação PWA | Portrait, standalone, ícones 192/512 |
| `.well-known/assetlinks.json` | Vínculo Android/TWA | Pacote `br.com.edmar.talktoyou` |

## 5. Modelo de dados identificado

Banco local: `TalkToYouDB`.

Tabela: `items`.

Schema Dexie: `++id,parentId,type,alarmTime`.

Campos funcionais:

- `id`: identificador local autoincrementado.
- `parentId`: hierarquia; `0` representa raiz.
- `type`: `folder`, `card` ou `emergency-phone`.
- `label`: texto base.
- `image`: foto base64 ou placeholder SVG.
- `audioBlob`: áudio gravado.
- `alarmTime`: horário opcional de alarme.
- `telephone`: número de telefone para `emergency-phone`.
- `composeMode`: em pastas, define se a pasta entra na frase falada.
- `systemKey`: identidade estável de item oficial.
- `isSystem`, `systemVersion`, `isEmergency`: metadados de seed.
- `customLabels`: personalização de rótulos por idioma.
- `createdAt`, `updatedAt`: auditoria local simples em itens do seed.

Persistência complementar:

- `localStorage`: idioma, voz, tamanho da grade, debounce, módulo Aprender, versões e pasta selecionada do Aprender.
- Cache API: arquivos estáticos do PWA.

## 6. Regras de negócio

1. Dados do usuário permanecem exclusivamente no aparelho, salvo exportação manual de backup.
2. O app deve funcionar offline após cache inicial e deve preservar personalizações locais.
3. Cards oficiais são identificados por `systemKey`; cards personalizados não são traduzidos automaticamente.
4. Cards oficiais podem ter rótulos personalizados por idioma em `customLabels`.
5. Editar card oficial não deve destruir o `label` original nem o vínculo com tradução/ícone.
6. Pastas podem ter `composeMode`; quando ativo, a fala inclui pasta + card.
7. Pastas sem `composeMode` não devem entrar na frase final.
8. Um item não pode ser movido para dentro de si ou de descendente.
9. Card comum pode ter `alarmTime`; alarme dispara overlay e fala no minuto configurado.
10. Alarmes só funcionam com o PWA aberto ou ativo o suficiente para rodar timers.
11. Múltiplos alarmes no mesmo minuto entram em fila.
12. Card `emergency-phone` fala o rótulo e depois abre `tel:{telephone}`.
13. Card `emergency-phone` não usa alarme; usa campo de telefone.
14. O usuário pode gravar áudio por card; áudio gravado tem prioridade sobre TTS.
15. Imagem escolhida é redimensionada para 300x300 JPEG.
16. Backup exporta todos os itens, convertendo `audioBlob` para base64.
17. Importação substitui a prancha atual e tenta rollback em falha.
18. Importação aceita JSON v3 e estruturas legadas compatíveis.
19. Limpeza de dados apaga banco, `localStorage` e `sessionStorage`.
20. Módulo Aprender só aparece quando ativado no menu.
21. Módulo Aprender usa cards existentes e valida a sequência correta.
22. Idiomas suportados: português, inglês e espanhol.
23. Links de ajuda/privacidade mudam conforme idioma.
24. Grade pode ser automática ou fixa entre 2 e 5 colunas.
25. Debounce anti-toque repetido é opcional e desligado por padrão.

## 7. Fluxos de usuário

### 7.1 Comunicação

1. Abrir app.
2. Visualizar raiz.
3. Tocar em pasta para navegar.
4. Tocar em card.
5. Sistema monta sequência.
6. Sistema fala por TTS ou áudio gravado.
7. Se for telefone/emergência, abre discador.

### 7.2 CRUD de prancha

1. Abrir menu.
2. Escolher incluir ou gerenciar.
3. Selecionar tipo: card, pasta ou telefone/emergência.
4. Preencher nome, pai e campos condicionais.
5. Opcionalmente escolher imagem e gravar áudio.
6. Salvar no IndexedDB.
7. Prancha recarrega na pasta de destino.

### 7.3 Backup e restauração

1. Exportar JSON de backup pelo menu.
2. Importar arquivo JSON.
3. Validar tamanho, formato e itens.
4. Confirmar substituição.
5. Apagar banco e inserir itens restaurados.
6. Recarregar app.
7. Em falha, restaurar snapshot anterior.

### 7.4 Alarme

1. Cuidador define `alarmTime` em card.
2. Monitor consulta horário atual a cada 15 segundos.
3. Se houver cards naquele minuto, enfileira.
4. Exibe overlay em tela cheia.
5. Fala "Hora de {card}".
6. OK fecha alarme atual e avança fila.

### 7.5 Módulo Aprender

1. Ativar no menu.
2. Card virtual "Aprender" aparece na raiz.
3. Escolher pasta de treino.
4. Iniciar jogo.
5. Sistema sorteia card alvo e distratores.
6. Fala a instrução.
7. Usuário toca cards na ordem correta.
8. Erro reinicia tentativa; acerto gera feedback.

## 8. Matriz de cobertura funcional Web → Mobile

| Funcionalidade Web | Arquivos Originais | Regra de Negócio | Tela Mobile | Sprint | Status |
| --- | --- | --- | --- | --- | --- |
| Splash/inicialização | `index.html`, `css/style.css`, `js/app.js` | Exibir carregamento e inicializar seed antes da prancha | Splash | Sprint 1 | Planejado |
| Prancha raiz | `index.html`, `js/app.js`, `css/style.css` | Mostrar itens com `parentId = 0` | Home/Prancha | Sprint 2 | Planejado |
| Navegação por pastas | `js/app.js`, `js/dexie-setup.js` | Pasta abre filhos e mantém histórico | Prancha | Sprint 2 | Planejado |
| Botão voltar interno | `index.html`, `js/app.js` | Voltar para pasta anterior ou raiz | App Shell | Sprint 2 | Planejado |
| Cards comuns | `js/app.js`, `js/audio-service.js` | Tocar card fala rótulo ou áudio gravado | Prancha | Sprint 3 | Concluído (fala do rótulo; áudio gravado na Sprint 5) |
| Composição de frases | `js/audio-service.js`, `js/app.js` | Pasta com `composeMode` entra na fala | Prancha | Sprint 3 | Concluído |
| TTS | `js/audio-service.js`, `js/app.js` | Usar idioma/voz configurados | Serviço de Áudio | Sprint 3 | Concluído via porta substituível (TTS nativo aguarda plugins; voz na Sprint 7) |
| Áudio gravado | `index.html`, `js/audio-service.js`, `js/app.js` | Áudio do usuário substitui TTS do card | Editor de Item | Sprint 5 | Concluído via porta substituível; plugin nativo pendente |
| Gravação de microfone | `js/audio-service.js`, `index.html` | Solicitar permissão e salvar Blob | Editor de Item | Sprint 5 | Parcial controlado: contrato pronto; captura nativa depende de plugins |
| Imagem personalizada | `index.html`, `js/app.js` | Redimensionar imagem para card | Editor de Item | Sprint 5 | Parcial controlado: referência otimizada via porta; câmera/galeria dependem de plugins |
| Placeholder oficial | `js/dexie-setup.js`, `js/app.js` | Usar emoji por `systemKey`/label legado | Design System/Card | Sprint 2 | Planejado |
| CRUD de card | `index.html`, `js/app.js` | Nome obrigatório, pai obrigatório, persistir item | Editor de Item | Sprint 4 | Concluído via repositório em memória substituível |
| CRUD de pasta | `index.html`, `js/app.js` | Pasta pode ter `composeMode` e não pode gerar ciclo | Editor de Item | Sprint 4 | Concluído |
| Detecção de ciclo | `js/app.js` | Bloquear mover pasta para descendente | Editor de Item | Sprint 4 | Concluído |
| Gerenciamento de itens | `index.html`, `js/app.js` | Listar e editar todos os itens | Gerenciar | Sprint 4 | Concluído |
| Excluir item | `js/app.js` | Excluir item e descendentes | Gerenciar/Editor | Sprint 4 | Concluído |
| Telefone/Emergência | `index.html`, `js/app.js`, `css/style.css` | Falar e abrir discador com `tel:` | Prancha/Editor | Sprint 6 | Concluído (discador via porta substituível; nativo pendente) |
| Cards ligar mamãe/papai | `js/dexie-setup.js`, `js/i18n.js`, `js/version.js` | Pré-carga oficial com telefone vazio editável | Emergência | Sprint 6 | Concluído |
| Alarme/despertador | `index.html`, `js/audio-service.js`, `css/style.css` | Disparar no minuto do card e enfileirar | Alarmes | Sprint 7 | Concluído (validação HH:mm, agendar/cancelar via porta substituível; disparo em background e UI de parar/confirmar dependem de plugin nativo) |
| Configuração de voz | `index.html`, `js/app.js`, `js/audio-service.js` | Persistir voz escolhida | Configurações | Sprint 7 | Concluído (voz/velocidade/tom persistidos e aplicados ao TTS) |
| Tamanho de cards | `index.html`, `js/app.js`, `css/style.css` | Persistir grade auto/2/3/4/5 colunas | Configurações | Sprint 3 | Concluído (persistência via porta em memória; nativa aguarda plugins) |
| Debounce | `index.html`, `js/app.js` | Bloquear toques repetidos por 1200ms quando ativo | Acessibilidade | Sprint 3 | Concluído |
| Internacionalização UI | `js/i18n.js`, `index.html`, `js/app.js` | Traduzir UI e persistir idioma | Configurações | Sprint 8 | Concluído (pt-BR, en-US, es-ES; chave `talktoyou_language`) |
| Tradução de cards oficiais | `js/i18n.js`, `js/app.js`, `js/dexie-setup.js` | Traduzir só oficiais por `systemKey` | Prancha | Sprint 8 | Concluído via `OfficialCardTranslations` + `ResolveItemLabel` |
| Labels customizados por idioma | `js/app.js`, `js/i18n.js` | Personalização por idioma prevalece | Editor de Item | Sprint 8 | Concluído (campos pt/en/es no editor; prioridade na fala/exibição) |
| Backup exportar | `js/app.js` | Gerar JSON v3 com dados e áudios base64 | Backup | Sprint 9 | Concluído (envelope TalkToYou v3 com metadados; áudio mobile exportado como referência `audioPath`) |
| Backup importar | `js/app.js` | Validar, confirmar, substituir e rollback | Backup | Sprint 9 | Concluído (validação estrutural, hierarquia, substituição e rollback lógico) |
| Backup legado | `js/app.js` | Aceitar array ou objeto `items[]` compatível | Backup | Sprint 9 | Concluído (array legado, objeto `items[]` e envelope v3) |
| Limpar dados | `index.html`, `js/app.js` | Avisar backup e apagar dados locais | Configurações | Sprint 9 | Concluído (restaura seed oficial após confirmação; backup recomendado na tela) |
| Exportar PDF | `js/pdf-service.js`, `js/vendor/jspdf.umd.min.js` | Uma página por pasta, cards em grade | Exportação | Sprint 10 | Concluído com alternativa mobile aprovada (documento imprimível copiável; serviço substituível para PDF nativo) |
| Ajuda/manual | `ajuda*.html`, `js/app.js` | Mostrar conteúdo por idioma | Ajuda | Sprint 10 | Concluído (pt-BR, en-US, es-ES em tela nativa) |
| Privacidade | `privacidade*.html`, `js/app.js` | Explicar local-first e permissões | Privacidade | Sprint 10 | Concluído (local-first, permissões e backup por idioma) |
| Doação/PIX | `index.html`, `js/app.js` | Copiar chave PIX com feedback | Apoio | Sprint 10 | Concluído (tela de apoio e cópia da chave PIX) |
| Módulo Aprender | `js/learning-service.js`, `js/app.js`, `css/style.css` | Ativar, escolher pasta, validar sequência | Aprender | Sprint 11 | Concluído (CONFIG → PLAYING → SUCCESS, composição, distratores e testes de estado) |
| PWA/offline | `sw.js`, `manifest.json` | Cache app shell e operar sem backend | Infra Mobile | Sprint 1 | Substituir por estratégia nativa |
| Versionamento | `js/version.js`, `js/app.js`, `js/dexie-setup.js` | Separar versão app/seed/schema | Core | Sprint 1 | Planejado |
| Seed oficial | `js/dexie-setup.js`, `js/i18n.js` | Sincronizar oficiais sem destruir usuário | Core/Data | Sprint 2 | Planejado |
| Android TWA | `.well-known/assetlinks.json`, `manifest.json` | Vínculo web→Android | Fora do mobile novo | N/A | Referência |
| Acessibilidade teclado/foco | `index.html`, `css/style.css`, `js/app.js` | Foco visível, trap modal, Enter/Espaço | Design System | Sprint 3 | Adaptar para mobile |

## 9. Bugs, limitações e oportunidades

### Matriz de riscos revalidada (jul/2026)

| Severidade | Alerta | Status | Evidência / ação |
|------------|--------|--------|------------------|
| ~~Alto~~ | Service Worker pré-cacheia `dexie.min.js` ausente | **Revogado** | Arquivo existe em `js/vendor/dexie.min.js`; `cache.addAll(FILES_TO_CACHE)` em `sw.js` deve concluir normalmente. |
| Médio | Alarmes dependem do app aberto (PWA) | **Confirmado** | `js/audio-service.js` usa `setInterval` consultando Dexie; navegador pode suspender timers em background. Mitigação planejada: notificações/agendamento nativo no mobile (`InMemoryAlarmScheduler` ainda é stub). |
| Médio | Mapas de seed/i18n/ícones duplicados | **Confirmado (parcialmente mitigado no mobile)** | PWA: `SYSTEM_SEED_ITEMS` (`dexie-setup.js`), `SYSTEM_CARDS` (`i18n.js`), emojis/placeholders (`dexie-setup.js`) e mapa legado em `app.js`. Mobile: seed unificado em `official_seed.json`; traduções ainda em `official_card_translations.dart`. Risco de drift permanece entre PWA e mobile até haver fonte única gerada. |
| ~~Baixo~~ | `input[type="tel"]` fora do CSS base | **Corrigido** | Seletor em `css/style.css` agora inclui `input[type="tel"]` junto a `text` e `time`. |
| Baixo | Fallback de versão em `app.js` | **Corrigido** | Objeto fallback usa `APP_VERSION` (alinhado a `js/version.js`); antes usava chave inexistente `APP_RUNTIME_VERSION`. |

### Limitações funcionais

- Alarmes no PWA dependem do app aberto; timers podem ser suspensos em background.
- Não há checagem proativa de cota de armazenamento.
- PDF trunca rótulos e depende de renderização de emoji do sistema.
- Idiomas são fixos em três opções.
- Importação é sempre substituição total; não há mesclagem.

### Oportunidades mobile

- Usar notificações/agendamento nativo para alarmes.
- Usar armazenamento estruturado com migrações explícitas.
- Unificar seed, traduções e ícones em uma fonte de dados única.
- Melhorar UX de edição com formulário por etapas.
- Adicionar confirmação forte para ligações de emergência, configurável pelo cuidador.
- Adicionar biometria/PIN opcional para áreas administrativas.
- Validar telefone por país sem bloquear números especiais.
- Adicionar testes automatizados por camada desde o início.

## 10. Arquitetura Mobile Proposta

Stack recomendada:

- Flutter estável.
- Material Design 3.
- Clean Architecture.
- Feature First.
- Repository Pattern.
- Dependency Injection.
- Banco local com migrações versionadas.
- Serviços de plataforma isolados por interfaces.

### Estrutura proposta

```text
mobile/
  lib/
    main.dart
    app/
      talk_to_you_app.dart
      app_router.dart
      app_theme.dart
    core/
      accessibility/
      audio/
      backup/
      database/
      errors/
      i18n/
      platform/
      seed/
      storage/
      utils/
    design_system/
      cards/
      buttons/
      dialogs/
      forms/
      layout/
    features/
      board/
        data/
        domain/
        presentation/
      item_editor/
      settings/
      backup_restore/
      alarms/
      learning/
      pdf_export/
      help_privacy/
      donation/
    shared/
      domain/
      presentation/
  assets/
  test/
    unit/
    widget/
    integration/
  docs/
```

### Decisões arquiteturais

- Clean Architecture separa regras de negócio de Flutter e banco local.
- Feature First reduz acoplamento e permite evolução por domínio.
- Repository Pattern preserva compatibilidade funcional com o IndexedDB atual, mas permite trocar banco.
- Dependency Injection torna serviços de TTS, microfone, discador e notificações testáveis.
- Material Design 3 melhora consistência mobile, acessibilidade e adaptabilidade.
- Seed oficial deve virar entidade versionada e testada, sem mapas paralelos.
- Backup deve ter DTOs versionados e validação isolada.

## 11. Product Backlog

### Épico 1 — Fundação mobile

Features:

- Criar projeto Flutter isolado em `mobile/`.
- Configurar arquitetura, tema, DI, lint e testes.
- Modelar entidades centrais: item, pasta, card, telefone, backup, seed.
- Implementar banco local e migrações iniciais.

### Épico 2 — Prancha CAA

Features:

- Renderizar pastas/cards em grid responsivo.
- Navegação hierárquica.
- TTS e composição de frases.
- Áudio gravado.
- Debounce/acessibilidade motora.

### Épico 3 — Personalização

Features:

- CRUD de cards/pastas/telefones.
- Imagem personalizada.
- Gravação de áudio.
- Gestão de itens e exclusão recursiva.

### Épico 4 — Segurança e continuidade

Features:

- Backup/exportação/importação v3 compatível.
- Restauração segura com rollback.
- Limpeza de dados com confirmação.
- Privacidade e permissões.

### Épico 5 — Funcionalidades avançadas

Features:

- Alarmes com agendamento nativo.
- Módulo Aprender.
- Exportação PDF/impressão.
- Ajuda, privacidade e apoio/PIX.

## 12. Planejamento por Sprints

### Sprint 1 — Fundação técnica

Objetivo: criar base Flutter isolada, arquitetura e testes mínimos.

Funcionalidades: projeto `mobile/`, tema Material 3, DI, entidades, contratos de repositório, banco local inicial.

Dependências: Flutter instalado e decisão final do banco local.

Estimativa: 5 a 8 dias.

Critérios de aceite:

- App compila.
- Estrutura Feature First criada.
- Testes unitários básicos passam.
- Documentação de arquitetura inicial criada.

Riscos: escolha de banco afetar migrações e backup.

### Sprint 2 — Seed e prancha básica

Objetivo: carregar pré-carga oficial e exibir prancha navegável.

Funcionalidades: seed oficial, sincronização versionada, grid, cards, pastas, placeholders.

Dependências: Sprint 1.

Estimativa: 6 a 9 dias.

Critérios de aceite:

- Raiz mostra pastas oficiais.
- Entrar/sair de pastas funciona.
- Seed não sobrescreve dados customizados.

Riscos: divergência entre seed web e mobile.

### Sprint 3 — Comunicação por voz e acessibilidade

Objetivo: tocar cards e falar mensagens.

Funcionalidades: TTS, composição de frases, debounce, tamanhos de grid, acessibilidade mobile.

Dependências: Sprint 2.

Estimativa: 5 a 8 dias.

Critérios de aceite:

- Card comum fala rótulo.
- Pasta com `composeMode` compõe frase.
- Preferências de grade/debounce persistem.

Riscos: diferenças de TTS por plataforma.

### Sprint 4 — CRUD estrutural

Objetivo: permitir personalização de cards e pastas.

Funcionalidades: criar/editar/excluir, gerenciar itens, anti-ciclo, seleção de pai.

Dependências: Sprint 2.

Estimativa: 7 a 10 dias.

Critérios de aceite:

- Nome obrigatório validado.
- Exclusão recursiva funciona.
- Ciclos são bloqueados.

Riscos: perda de dados por edição incorreta.

### Sprint 5 — Mídia personalizada

Objetivo: imagem e áudio do usuário.

Funcionalidades: imagem, câmera/galeria, microfone, reprodução de áudio gravado.

Dependências: Sprint 4.

Estimativa: 7 a 10 dias.

Critérios de aceite:

- Permissões tratadas.
- Imagem otimizada salva.
- Áudio gravado substitui TTS.

Riscos: permissões Android/iOS e tamanho de arquivos.

### Sprint 6 — Telefone/Emergência

Objetivo: implementar cards de ligação com segurança.

Funcionalidades: `emergency-phone`, Ligar mamãe/papai, discador, UX de aviso/configuração.

Dependências: Sprint 4.

Estimativa: 4 a 6 dias.

Critérios de aceite:

- Card fala e abre discador.
- Número vazio não tenta ligar.
- Visual diferencia o card.

Riscos: chamadas acidentais e variação de discadores.

### Sprint 7 — Alarmes e configurações de voz

Objetivo: substituir timers web por mecanismo mobile robusto.

Funcionalidades: alarmes, notificações/agendamento, fila, voz preferida.

Dependências: Sprint 3.

Estimativa: 8 a 12 dias.

Critérios de aceite:

- Alarmes disparam com app em background conforme suporte da plataforma.
- Usuário consegue parar/confirmar alarme.

Riscos: restrições Android/iOS para alarmes exatos.

### Sprint 8 — Internacionalização

Objetivo: suportar pt-BR, en-US e es-ES com personalização por idioma.

Funcionalidades: UI traduzida, cards oficiais traduzidos, labels customizados.

Dependências: Sprint 4.

Estimativa: 5 a 8 dias.

Critérios de aceite:

- Troca de idioma atualiza UI e cards oficiais.
- Cards personalizados não são traduzidos automaticamente.

Riscos: drift de traduções.

### Sprint 9 — Backup, restauração e limpeza

Objetivo: preservar portabilidade com compatibilidade Web.

Funcionalidades: exportar/importar JSON v3, validar, rollback, limpar dados.

Dependências: Sprints 1, 4, 5, 8.

Estimativa: 8 a 12 dias.

Critérios de aceite:

- Mobile importa backup web v3.
- Web importa backup mobile compatível.
- Rollback funciona em erro.

Riscos: Blob/base64, ids e parentIds.

### Sprint 10 — Conteúdo auxiliar e PDF

Objetivo: entregar recursos de suporte.

Funcionalidades: ajuda, privacidade, PDF, PIX.

Dependências: Sprints 2, 8, 9.

Estimativa: 6 a 9 dias.

Critérios de aceite:

- Ajuda e privacidade por idioma.
- PDF funcional ou alternativa mobile aprovada.

Riscos: impressão/PDF em mobile variar por plataforma.

### Sprint 11 — Módulo Aprender

Objetivo: recriar atividade de aprendizagem em experiência nativa.

Funcionalidades: ativar módulo, escolher pasta, sortear alvo, validar sequência.

Dependências: Sprints 2, 3, 8.

Estimativa: 8 a 12 dias.

Critérios de aceite:

- Fluxo CONFIG → PLAYING → SUCCESS preservado.
- Distratores e composição funcionam.
- Testes de estado passam.

Riscos: UX precisa ser reavaliada para crianças e baixa visão.

## 13. Estratégia de testes

Cada Sprint deve ter:

- Testes unitários de entidades, use cases, seed e validações.
- Testes de widget para telas e estados visuais.
- Testes de integração para fluxos críticos.
- Validação manual em Android real.
- Revisão de acessibilidade.
- Revisão de segurança/permissões.

Fluxos obrigatórios de regressão:

- Importar backup web.
- Criar card, pasta e telefone.
- Editar card oficial sem perder tradução.
- Gravar áudio e tocar.
- Navegar e voltar.
- Acionar alarme.
- Trocar idioma.
- Rodar Aprender.

## 14. Pendente para autorização

Antes da Fase 5, confirmar:

1. Criar `mobile/` agora?
2. Banco local preferido: Drift/SQLite, Isar, Hive ou outro.
3. Plataformas alvo iniciais: Android apenas ou Android+iOS.
4. Política para chamadas de emergência: abrir direto após fala ou mostrar confirmação configurável.
5. Manter compatibilidade bidirecional de backup Web↔Mobile como requisito de produção.

