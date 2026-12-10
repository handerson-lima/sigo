# Trabalho diferido — SIGO

Atualizado em 2026-09-24.

## Deferred from: code review (2026-09-23) — story 3-infraestrutura-segura-para-gestao-de-logos

- Handler `processLogo` nunca executado por teste algum (`functions/src/index.ts:332-356`) — deferred: o repo não tem harness que execute handlers de trigger Storage (`test:emulators` não inclui o emulador de functions); criar esse harness excede o escopo desta mudança.

## Correções C0–C6 — status

O [plano de correções](../../docs/plano-de-correcao-2026-09-15.md) foi **aprovado pelo usuário** (`sprint-status.yaml`: `correction_plan: approved_by_user`). Os pacotes C0–C6 foram **validados com resultado ACEITO em desenvolvimento** ([validação](../../docs/validacao-c0-c6.md)); a implantação em produção **segue pendente** de autorização (`production_deployment: not_authorized_by_this_plan`) e é apresentada separadamente. Manter os privilégios globais de dev é uma decisão já confirmada pelo usuário.

## Expansão depois da estabilização

- Compras/NF, fornecedores, parcelas e integração com estoque.
- Custo médio, rateios e apropriação por lote.
- RH, equipes, presença e política de custos.
- EPI, assinaturas e evidências.
- Qualidade, cronograma, documentos e visão 360.

Requisitos anteriores permanecem [arquivados](../../docs/archive/2026-09-15-planejamento-anterior/README.md), sujeitos a refinamento para a hierarquia construtora/obra e o papel dev preservado.

## Review Story 1.8 — findings adiados

- source_spec: `spec-1-8-recalculo-modulos.md`
  summary: Flash momentâneo na troca de obra durante rebuild do provider
  evidence: Race condition entre streams; AccessGuard cobre no nível de rota

- source_spec: `spec-1-8-recalculo-modulos.md`
  summary: financeiro inconsistente entre caminhos obraId/null no AccessGuard
  evidence: Comportamento pré-existente não causado por esta story

- source_spec: `spec-1-8-recalculo-modulos.md`
  summary: null obraDoc tratado como ativo no currentPermissionsProvider
  evidence: Fallback intencional para obras sem documento; AccessGuard cobre

- source_spec: `spec-1-8-recalculo-modulos.md`
  summary: dupla normalização normalizeModule em sidebar e dashboard
  evidence: Idempotente hoje; risco teórico se mapping crescer

- source_spec: `spec-1-8-recalculo-modulos.md`
  summary: ObraSwitcher sem tratamento de erro em stream
  evidence: Degradção silenciosa aceitável; widget oculto em caso de erro

- source_spec: `spec-1-8-recalculo-modulos.md`
  summary: _resolveRoute catch silencioso no GoRouterState
  evidence: Fallback intencional; ObraSwitcher não renderizado fora de contexto de obra

- source_spec: `spec-1-8-recalculo-modulos.md`
  summary: sidebar isActive sem teste de widget
  evidence: Guarda UI-only; rota protegida por AccessGuard

- source_spec: `spec-1-8-recalculo-modulos.md`
  summary: dashboard isActive sem teste de widget
  evidence: Guarda UI-only; rota protegida por AccessGuard

## Deferred from: code review of spec-1-8-recalculo-modulos.md (2026-09-16)

- ObraSwitcher sem feedback de loading/erro; hint generico; ids duplicados; overflow — UI polish pre-existente, fora dos ACs
- Financeiro inconsistente entre caminho obraId/null — pre-existente, nao causado por esta story
- Normalizacao sem trim/lowercase; campos nao-lista — spec exige so aliases exatos
- Flash/skeleton em sidebar/dashboard durante loading — rota protegida por AccessGuard com spinner; UI-only
- obraDoc nulo tratado como ativo — fallback intencional documentado; AccessGuard cobre

## Implantação

Nenhuma migração, publicação ou alteração de dados de produção foi executada nesta atualização documental. Preparar resultado concreto, simulação e recuperação antes de solicitar implantação.

## Deferred from: review of spec-0-1-registrar-decisoes.md (2026-09-21)

- source_spec: `_bmad-output/implementation-artifacts/spec-0-1-registrar-decisoes.md`
  summary: Template de reprovação e guarda anti-duplicata para Aceite em docs/task.md
  evidence: edge findings mostram reexecução anexando headings duplicados e sem template de reprovação; low, fora do intent transcricional
- source_spec: `_bmad-output/implementation-artifacts/spec-0-1-registrar-decisoes.md`
  summary: Checagem de concorrência em last_updated do sprint-status.yaml
  evidence: maybe-false unverified medium; sem evidência de perda, mas escrita sem merge check; o que assentaria: ler timestamp base antes de escrever e retry em mismatch

- source_spec: `_bmad-output/implementation-artifacts/spec-8-3-detalhe-do-membro.md`
  summary: Sheet de detalhe pode ficar em loading infinito se streams de obras não emitirem offline sem cache (sem timeout no bloco)
  evidence: maybe-false; `contagemObrasMetaProvider.carregando` sem emissão mantém spinner; settles com teste de stream não-emitting + expect de erro/timeout ou evidência do comportamento Firestore offline em `cachedList`

- source_spec: `_bmad-output/implementation-artifacts/spec-9-2-atribuir-admin-erros-e-offline.md`
  summary: checkConnectivity sem timeout pode pendurar setMembership se a platform channel não responder
  evidence: maybe-false unverified medium; spinner preso no diálogo se checkConnectivity nunca completar; o que assentaria: teste forçando platform channel pendurada ou evidência de que a channel sempre completa/erro

## Deferred from: retro epic-10 — gaps de verificação restantes (2026-09-22)

Findings 19–21 fechados em `spec-estabilizar-vinculos-epicos-8-10` (setCargo real, wiring Trocar cargo, prefill via overflow). Resto adiado (regressão limitada ao subconjunto prioritário).

- source_spec: `_bmad-output/implementation-artifacts/epic-10-retro-2026-09-22.md`
  summary: "Finding 22 — invalidação de providers nunca assertada (zero testes observam rebuild pós-mutação; apagar qualquer bloco `ref.invalidate` fica verde)"
  evidence: fechar exige harness de observação de rebuild pós-mutação; fora do subconjunto prioritário 19–21 desta rodada

- source_spec: `_bmad-output/implementation-artifacts/epic-10-retro-2026-09-22.md`
  summary: "Finding 23 — N+1 e progresso não testados com 2 obras confirmadas (happy path de CF é `nObras: 1`; diálogo `Desativando...` sem teste)"
  evidence: regressão N→1 passaria; ligado a `epic-10-fix-desativar-partial-invalidation` (findings 9, 15) que ainda está open

- source_spec: `_bmad-output/implementation-artifacts/epic-10-retro-2026-09-22.md`
  summary: "Finding 24 — a11y dos surfaces novos sem asserção (Esc/foco/≥48dp/`Editar vínculo`/textScale 1.3 nos dialogs 10.x e no overflow)"
  evidence: pares do finding 12; parte coberta por `epic-10-fix-a11y-overflow` (open); asserções de teste ficam para depois do fix de alvos ≥48dp

- source_spec: `_bmad-output/implementation-artifacts/spec-estabilizar-vinculos-epicos-8-10.md`
  summary: "`_temConectividade` em `MembrosRepository.setCargo` sem `.timeout` pode pendurar o diálogo se a platform channel de connectivity nunca completar"
  evidence: mesma classe do finding 9.2 já adiado para `setMembership` (maybe-false); comportamento pré-existente preservado na extração para `_temConectividade`; settles com teste forçando channel pendurada ou evidência de que a channel sempre completa/erro
- source_spec: `_bmad-output/implementation-artifacts/spec-corrigir-firestore-indexes-json.md`
  summary: Adicionar validação de firestore.indexes.json (chaves de topo únicas) ao CI
  evidence: Bug de chave duplicada passou silenciosamente; parsers aceitam chave duplicada mantendo só a última — nenhuma checagem existe no repo.
- source_spec: `_bmad-output/implementation-artifacts/spec-corrigir-firestore-indexes-json.md`
  summary: Reconciliar firestore.indexes.json com produção (firebase firestore:indexes / deploy) e decidir sobre fieldOverrides de userId
  evidence: Índices provavelmente não existem em produção; fieldOverrides pré-existentes podem desabilitar índices single-field COLLECTION/DESCENDING de userId; deploy é ação externa irreversível.
- source_spec: `_bmad-output/implementation-artifacts/spec-corrigir-firestore-indexes-json.md`
  summary: Declarar índices ausentes para chamadas (construtoraId+date), movimentacoes (obraId, obraId+loteId) e fornecedores (status+razaoSocial)
  evidence: Queries em chamada_repository.dart, custos_360_repository.dart e fornecedores_repository.dart sem entrada correspondente no arquivo; gap pré-existente, não causado por esta correção.
- source_spec: `_bmad-output/implementation-artifacts/spec-corrigir-firestore-indexes-json.md`
  summary: Melhorias auxiliares: firebase.test.json declarar índices, teste que valide o arquivo, filtro server-side em users_list_screen
  evidence: Config/testes/otimizações pré-existentes fora do escopo da correção da chave duplicada.

- source_spec: `spec-hardening-credenciais-seed.md`
  summary: Ampliar cobertura de nomes de credencial ignorados/verificados (credentials.json, google-services.json, chaves de PEM/JKS etc.)
  evidence: Padrões atuais cobrem serviceAccountKey/service-account/firebase-adminsdk/extensões .pem/.key/.cert/.p12/.env; nomes extras não estavam no intent e algum (google-services.json) é legitimamente commitável em Flutter.

- source_spec: `spec-hardening-credenciais-seed.md`
  summary: Varredura de conteúdo e histórico git (gitleaks/trufflehog) para além de nomes de arquivos rastreados
  evidence: A CI atual só examina nomes no HEAD; chave colada em código ou já presente em commit antigo passaria; fora do escopo do hardening de seed.

- source_spec: `spec-hardening-credenciais-seed.md`
  summary: Contrapartida local da checagem (script em package.json, pre-commit) e DX (seed:cloud, runbook de exportação da env)
  evidence: Padrões duplicados entre .gitignore e ci.yml podem divergir; desenvolvedor só descobre no push; inventory.cjs ainda sugere caminho ./service-account.json na árvore.

- source_spec: `spec-hardening-credenciais-seed.md`
  summary: Testes automatizados de regressão para os caminhos de falha do seed em modo cloud
  evidence: Harness node --test existe em functions; hoje a proteção contra reintrodução do fallback é só code review.

## Deferred from: code review of spec-0-2-definir-politica.md (2026-09-24)

- source_spec: `_bmad-output/implementation-artifacts/spec-0-2-definir-politica.md`
  summary: Corrigir aceite C5 de Chrome/Safari móvel marcado concluído em docs/task.md:73.
  evidence: docs/validacao-c0-c6.md:139 ainda lista testes de Safari móvel e Chrome Android; divergência anterior à Story 0-2, fora do changeset documental.
- source_spec: `_bmad-output/implementation-artifacts/spec-0-2-definir-politica.md`
  summary: Reconciliar edição de epic-0-context.md com restrição de somente leitura no Code Map da Story 0-2.
  evidence: commits da história alteraram objetivo e adicionaram seções ao contexto do épico; por ser arquivo de contexto de agente, requer fluxo próprio.

- source_spec: `_bmad-output/implementation-artifacts/spec-epic-4-retro-item-1-modularizar-chamada-form.md`
  summary: Fixar snapshot consistente ou bloquear edições durante salvamento da chamada (high) — RESOLVIDO por `spec-corrigir-concorrencia-salvamento-chamada.md` (single-flight + snapshot antes do await + guards).
  evidence: Implementado e coberto por 8 testes de regressão em `chamada_form_screen_test.dart`; 47 testes RH verdes.

## Deferred from: review of spec-corrigir-concorrencia-salvamento-chamada.md (2026-09-24)

- source_spec: `_bmad-output/implementation-artifacts/spec-corrigir-concorrencia-salvamento-chamada.md`
  summary: Unicidade data/obra e atomicidade check→save no repositório de chamadas (transação/precondição Firestore).
  evidence: medium real e pré-existente; `saveChamada` grava UUID novo sem constraint; TOCTOU entre `findCrossObraApontamentos` e `saveChamada`.

- source_spec: `_bmad-output/implementation-artifacts/spec-corrigir-concorrencia-salvamento-chamada.md`
  summary: Retificação sem precondição de versão + `SetOptions(merge: true)` pode sofrer lost update entre editores.
  evidence: medium real e pré-existente em `chamada_repository.dart:141-143` + `versaoAuditoria + 1` no cliente.

- source_spec: `_bmad-output/implementation-artifacts/spec-corrigir-concorrencia-salvamento-chamada.md`
  summary: Race na troca de equipe — `_syncWorkersList` roda com `_defaultLotId` stale enquanto `getDefaultLot` ainda pendura; workers não re-sincronizam quando o lote chega.
  evidence: medium real e pré-existente (`chamada_form_screen.dart` wrapper `onTeamChanged` + `_onTeamChanged` async); assentaria com teste de troca de equipe com `getDefaultLot` atrasado.

- source_spec: `_bmad-output/implementation-artifacts/spec-corrigir-concorrencia-salvamento-chamada.md`
  summary: Trocar equipe na tela de retificação esvazia `_workers` permanentemente (`_syncWorkersList` retorna cedo quando `_existingChamada != null`).
  evidence: medium real e pré-existente; assentaria com teste de retificação + `onTeamChanged`.

- source_spec: `_bmad-output/implementation-artifacts/spec-corrigir-concorrencia-salvamento-chamada.md`
  summary: Sync de workers por comprimento de lista (sem merge por `workerId`) — troca 1-a-1 não refresca; mudança de contagem apaga marcações/rateio.
  evidence: medium real e pré-existente em `_syncWorkersList`.

- source_spec: `_bmad-output/implementation-artifacts/spec-corrigir-concorrencia-salvamento-chamada.md`
  summary: `_loadInitialData` sem try/catch — `getChamada` quebrando vira unhandled async e `_initialized` nunca seta; `chamadaId` inexistente cai em modo nova sem aviso.
  evidence: maybe-false unverified medium; assentaria com repo que lança em `getChamada` + asserção de UI de erro/retry; pré-existente.

- source_spec: `_bmad-output/implementation-artifacts/spec-corrigir-concorrencia-salvamento-chamada.md`
  summary: SnackBar "Ver Chamada" usa `context.pushReplacement` sem `context.mounted` — snackBar pode sobreviver à rota.
  evidence: maybe-false unverified medium; assentaria com teste de tap na ação após navegar para longe; pré-existente.

- source_spec: `_bmad-output/implementation-artifacts/spec-corrigir-concorrencia-salvamento-chamada.md`
  summary: `onWorkerChanged` sem guarda de bounds e view recebe `_workers` viva — index obsoleto derrubaria RangeError em vez de no-op.
  evidence: maybe-false unverified medium; assentaria com caminho reproduzível em que a lista encolhe entre build e callback; lista viva pré-existente.

- source_spec: `_bmad-output/implementation-artifacts/spec-corrigir-concorrencia-salvamento-chamada.md`
  summary: Demais findings low adiados: isFormValid sem `lotesValidosDaObra`; data duplicada só advisory sem teste; `_syncWorkersList` muta em build; conflito mostra `obraId` cru; `saveDefaultLot` sem tratamento de erro; sem teste de write lento/wiring do sticky bar; exceção crua no snackbar; uid fallback `unknown`; sem `PopScope`; `findChamadaByDate` da fixture sempre null; date picker 2020–2035.
  evidence: todos pré-existente ou gap de cobertura fora do intent de concorrência; ver Review Triage Log da spec.

- source_spec: `_bmad-output/implementation-artifacts/spec-11-1-navegacao-loteamento-quadra-lote.md`
  summary: As Boundaries do spec descrevem a hierarquia em plural (`/construtoras/:cId/...`) enquanto o app usa o singular (`/construtora/:cId`).
  evidence: divergência real de documentação; o singular é a convenção de todo o app (`ConstrutoraPaths.detail`) e a navegação funciona; pré-existente, não introduzido pela 11.1.

- source_spec: `_bmad-output/implementation-artifacts/spec-11-1-navegacao-loteamento-quadra-lote.md`
  summary: Ramos `error`/`loading` das listagens de loteamentos, quadras e lotes não têm testes.
  evidence: lacuna de cobertura real (só vazio/dados/rebuild são exercitados); sem defeito demonstrado no comportamento atual.

- source_spec: `_bmad-output/implementation-artifacts/spec-11-1-navegacao-loteamento-quadra-lote.md`
  summary: `watchLoteamentosProvider`/`watchQuadrasProvider`/`watchLotesProvider` são `StreamProvider.family` sem `autoDispose`, mantendo subscriptions do Firestore por toda a sessão.
  evidence: padrão já usado por setores/equipes; `autoDispose` reintroduziria o `AsyncLoading` que a história quer evitar; decisão de ciclo de vida de provider a revisitar.

## Deferred from: code review of spec-11-1-navegacao-loteamento-quadra-lote (2026-09-24)

- `StreamProvider.family` sem `autoDispose` acumula subscriptions do Firestore. source_spec: `_bmad-output/implementation-artifacts/spec-11-1-navegacao-loteamento-quadra-lote.md`; location: `app/lib/src/features/loteamentos/data/loteamento_repository.dart:36`. Evidence: padrão pré-existente de setores/equipes; `autoDispose` reintroduziria o `AsyncLoading` que a história quer evitar; decisão de ciclo de vida de provider a revisitar.

## Deferred from: code review of spec-11-3-corrige-navegacao-hierarquia (2026-09-24)

- `LoteHierarchySelector`: ids retidos (loteamento/quadra) ausentes após refresh geram dropdowns vazios. source_spec: `_bmad-output/implementation-artifacts/spec-11-3-corrige-navegacao-hierarquia.md`; location: `app/lib/src/features/lotes/presentation/widgets/lote_hierarchy_selector.dart`. Evidence: borda pré-existente de dados; o `_valorSeguro` só protege `initialValue`, não o gate do nível seguinte.

- `chamada_form_screen`: editar uma chamada não repõe loteamento/quadra do lote padrão salvo (só `_defaultLotId`). source_spec: `_bmad-output/implementation-artifacts/spec-11-3-corrige-navegacao-hierarquia.md`; location: `app/lib/src/features/rh/presentation/chamada_form_screen.dart`. Evidence: o caminho antigo (`dummy_loteamento`/`dummy_quadra`) já retornava vazio em produção; repor exigiria resolver o pai do lote.

- source_spec: `_bmad-output/implementation-artifacts/spec-11-3-corrige-navegacao-hierarquia.md`
  summary: Criar telas/ações de criação para Loteamento e Quadra (e Setor/Equipe) na hierarquia; hoje só Lote tem `AddLoteScreen` roteada.
  evidence: `LoteamentoRepository.createLoteamento` e `QuadraRepository.createQuadra` existem, mas nenhum formulário/rota os usa; as listagens novas ficam sem CTA de criação nesses níveis (spec-11-3 só entregou vazio + CTA de Lote por não haver formulário).

## Deferred from: code review of spec-12-2-ocultar-construtoras-inativas-na-listagem (2026-09-24)

- source_spec: `_bmad-output/implementation-artifacts/spec-12-2-ocultar-construtoras-inativas-na-listagem.md`
  summary: Regras wildcard `/{path=**}/construtora_members/{uid}`, `/{path=**}/members/{uid}` e `/{path=**}/movimentacoes/{id}` (`firestore.rules:214-216`) continuam legíveis sem exigir construtora ativa.
  evidence: pré-existente e não introduzido pela 12.2 (`movimentacoes` é liberado a qualquer usuário autenticado); o bloqueio global da 12.2 cobre as regras derivadas de `member(c)`, não esses wildcards. Revisar se algum deve ser gated por construtora ativa.

- source_spec: `_bmad-output/implementation-artifacts/spec-12-2-ocultar-construtoras-inativas-na-listagem.md`
  summary: `npm run test:rules` (security-rules.test.cjs) não é executado no caminho normal de verificação/CI.
  evidence: `functions/package.json:15` define o script, mas nenhum job de CI o invoca (CI roda só `npm test`); regressões de autorização não geram sinal automático. A verificação da 12.2 é manual.

- source_spec: `_bmad-output/implementation-artifacts/spec-12-2-ocultar-construtoras-inativas-na-listagem.md`
  summary: Acesso por rota direta a uma construtora inativa exibe estado de erro em vez de "Acesso Negado".
  evidence: `AccessGuard` decide o acesso apenas pelo doc de vínculo (`app/lib/src/common_widgets/access_guard.dart:30-37`), que segue legível com a construtora inativa; `getConstrutoraObras` então falha com `permission-denied` e a tela mostra `Erro: ...`. Dados não são expostos (negação server-side); só o UX de rota direta/stale é afetado.

## Deferred from: code review of spec-13-1-atualizar-esquema-dados-raiz-firestore (2026-09-25)

- source_spec: `_bmad-output/implementation-artifacts/spec-13-1-atualizar-esquema-dados-raiz-firestore.md`
  summary: `EtapaRepository.createDefaultEtapas` não é chamado no fluxo de criação de Lote, então todo Lote criado pela UI nasce sem as 5 etapas fixas.
  evidence: `createDefaultEtapas` só aparece em `app/lib/src/features/etapas/data/etapa_repository.dart` e em fakes de teste; `AddLoteScreen._submit` (`app/lib/src/features/lotes/presentation/add_lote_screen.dart`) cria o Lote sem semear etapas. O AC 13.1 é condicional ("when chamo createDefaultEtapas") e a ramificação/criação de etapas por Lote é o escopo da Story 13.3 (epic-13-context).

- source_spec: `_bmad-output/implementation-artifacts/spec-13-1-atualizar-esquema-dados-raiz-firestore.md`
  summary: O caminho de `batch.commit()` de `createDefaultEtapas` não tem teste; só a função pura `buildDefaultEtapas` é exercitada.
  evidence: `app/test/etapa_repository_test.dart` invoca `EtapaRepository.buildDefaultEtapas`; não há mock/harness de Firestore em Dart no `app/pubspec.yaml` (sem mockito/firebase-mock), então validar o batch exigiria infraestrutura nova.

- source_spec: `_bmad-output/implementation-artifacts/spec-13-1-atualizar-esquema-dados-raiz-firestore.md`
  summary: Nenhum teste executa os repositórios reais com Firestore, então o isolamento multi-tenant por foreign keys (`where('construtoraId'|...)`) não é verificado.
  evidence: `app/test/loteamento_quadra_lote_providers_test.dart` e os testes de tela usam fakes/overrides; não há emulador Firestore para Dart no repo (só a suíte de rules em Node). Remover um `.where('loteamentoId', ...)` em `quadra_repository.dart` não quebraria nenhum teste executado.

- source_spec: `_bmad-output/implementation-artifacts/spec-13-1-atualizar-esquema-dados-raiz-firestore.md`
  summary: As rules top-level novas (`loteamentos`, `quadras`, `lotes`, `etapas`, `equipes`) não têm casos no emulador; `security-rules.test.cjs` cobre apenas caminhos aninhados.
  evidence: `functions/test/security-rules.test.cjs` não referencia as 5 coleções; `functions/package.json` expõe `test:rules`, mas o CI roda `npm test` (`unit.cjs`) e `flutter analyze/test`, não `test:rules` (`.github/workflows/ci.yml`). Já há um defer correlato da 12.2 sobre esse script fora do CI.

- source_spec: `_bmad-output/implementation-artifacts/spec-13-1-atualizar-esquema-dados-raiz-firestore.md`
  summary: Rotas legadas `/setores` ficam sem redirect, a hierarquia de Etapa não é surfada na UI e restam rótulos "Setores" (`sigo_sidebar.dart:237`, `obra_dashboard_screen.dart:146`).
  evidence: o escopo congelado da 13.1 é camada de dados (models/repositories/providers/rules); rotas declarativas e drill-down de UI são o objetivo explícito da Story 13.2 (epic-13-context), e a 13.3/13.4 estendem a hierarquia.

- source_spec: `_bmad-output/implementation-artifacts/spec-13-1-atualizar-esquema-dados-raiz-firestore.md`
  summary: `Etapa` usa codec de data ISO string, divergindo de `Equipe` (Firestore Timestamp).
  evidence: `app/lib/src/features/etapas/domain/etapa.dart` não usa `_dateTimeFromTimestamp`; segue o estilo de `lote.dart`/`quadra.dart`. A unificação dos codecs nos 5 models é a retro-item 39 (já aberta).

## Deferred from: code review of spec-11-2-navegacao-lote-setor-equipe (2026-09-26)

Revisão de homologação feita sobre o código atual do escopo 11.2 (nível 4 "Setor" renomeado para `Etapa`). A maior parte dos achados é pré-existente da 13.1 e já está registrada acima; repetida aqui apenas para rastreio do review.

- source_spec: `_bmad-output/implementation-artifacts/spec-11-2-navegacao-lote-setor-equipe.md`
  summary: Codec de data de `Etapa` (ISO string) e null handling (`snapshot.data()!`, `Equipe.fromJson(snapshot.data() ?? {})`) podem lançar em docs com Timestamp/sem campos.
  evidence: Duplicata do defer da 13.1 (`deferred-work.md`, linha 247) e retro-item 39; pré-existente, não causal da 11.2.

- source_spec: `_bmad-output/implementation-artifacts/spec-11-2-navegacao-lote-setor-equipe.md`
  summary: Sem testes das leituras reais `watchEtapas`/`watchEquipes`, do seed `createDefaultEtapas` sem batch e das rules top-level.
  evidence: Duplicata dos defers da 13.1 (lines 231-241); não há harness Dart de Firestore real e `test:rules` está fora do CI.

- source_spec: `_bmad-output/implementation-artifacts/spec-11-2-navegacao-lote-setor-equipe.md`
  summary: `watchEtapasProvider`/`watchEquipesProvider` são `StreamProvider.family` sem `autoDispose`, retendo listeners por parâmetro.
  evidence: Duplicata do defer da 11-1 (line 199): padrão pré-existente; `autoDispose` reintroduziria `AsyncLoading`.

- source_spec: `_bmad-output/implementation-artifacts/spec-11-2-navegacao-lote-setor-equipe.md`
  summary: Sem cascata/limpeza de `etapas`/`equipes` órfãos ao apagar loteamento/quadra/lote pai.
  evidence: Comportamento típico de denormalização; sem impacto imediato e sem ação definida.

- source_spec: `_bmad-output/implementation-artifacts/spec-11-2-navegacao-lote-setor-equipe.md`
  summary: Duas hierarquias de `lotes` coexistem (`lotes` raiz vs `construtoras/{c}/obras/{o}/lotes`).
  evidence: Duplicata do defer da 13.2 (line 259); estado transitório 13.1→13.3, AD-1/retro-item 35.

- source_spec: `_bmad-output/implementation-artifacts/spec-11-2-navegacao-lote-setor-equipe.md`
  summary: Escopo extra fora dos ACs da 11.2 — seed automático de etapas e fluxo "Novo Lote" (`AddLoteScreen`).
  evidence: Trabalho dos épicos 13.x; não exigido pelas Tasks/Acceptance da 11.2.

## Deferred from: planning of spec-13-2-rotas-declarativas-drill-down (2026-09-25)

- source_spec: `_bmad-output/implementation-artifacts/spec-13-2-rotas-declarativas-drill-down.md`
  summary: Higienizar o estado global de navegação `obraSelecionadaProvider`/`ObraSwitcher`, que deveria ser derivado da URL conforme o AD-2.
  evidence: `app/lib/src/features/construtoras/presentation/membros_providers.dart:206-217` (`obraSelecionadaProvider`) e `app/lib/src/common_widgets/sigo_top_bar.dart:206-282` (switcher navegando por estado). Decidido diferir para focar a 13.2 no drill-down Construtora→Loteamento→Quadra; os módulos obra-scoped permanecem funcionais até a higienização.

## Deferred from: code review (2026-09-25) — spec-13-2-rotas-declarativas-drill-down

- source_spec: `_bmad-output/implementation-artifacts/spec-13-2-rotas-declarativas-drill-down.md`
  summary: Duas fontes de verdade — `loteamentos` (top-level, escrita por `_AddLoteamentoDialog`) vs `construtoras/{cId}/obras` (fluxos obra-scoped de membros/RH etc.), sem sincronização.
  evidence: `app/lib/src/features/loteamentos/presentation/loteamentos_list_screen.dart:142` grava em `loteamentos` (top-level, AD-1), enquanto os fluxos de vínculo seguem em `construtoras/{cId}/obras`. Estado transitório da migração 13.1→13.3; a higienização das entidades/rotas `obra` é escopo da 13.3.

- source_spec: `_bmad-output/implementation-artifacts/spec-13-2-rotas-declarativas-drill-down.md`
  summary: Landing de membro ativo sem o módulo `lotes` — o card de construtora manda para `/construtoras/:cid`, que redireciona incondicionalmente para `/construtoras/:cid/loteamentos` (sob `AccessGuard(module: 'lotes')`), resultando em `AccessDenied`; `ObrasListScreen` ficou órfã e o import em `construtora_routes.dart:6` sem uso.
  evidence: `app/lib/src/features/construtoras/routing/construtora_routes.dart:40-50` e `app/lib/src/features/construtoras/presentation/construtoras_list_screen.dart:75-80`. Decisão diferida por não haver caso de uso real hoje; reavaliar quando surgir membro ativo sem o módulo `lotes`.

## Deferred from: code review of spec-12-1-adicionar-controle-de-ativacao-de-construtora-no-painel-dev (2026-09-26)

- source_spec: `_bmad-output/implementation-artifacts/spec-12-1-adicionar-controle-de-ativacao-de-construtora-no-painel-dev.md`
  summary: Inativar pela UI da Story 12.1 não suspende o acesso por si só — o commit `ed53736` só grava `isActive`; não há filtro de query nem enforcement em `firestore.rules`.
  evidence: O enforcement (`.where('isActive', isEqualTo: true)` + `activeConstrutora` em `member(c)`) é o escopo explícito da Story 12.2 (`spec-12-2-ocultar-construtoras-inativas-na-listagem.md`), presente no HEAD mas ausente no commit `ed53736`. Fora dos ACs da 12.1 (epics.md:246-256).

## Deferred from: homologação of spec-12-2-ocultar-construtoras-inativas-na-listagem (2026-09-26)

Recorte: commits `07171a8` + `c0be5c4` vs baseline `ed53736`; 4 camadas. Veredito: homologada; patch de teste aplicado (copy de vazio do dev). Defers abaixo.

- source_spec: `_bmad-output/implementation-artifacts/spec-12-2-ocultar-construtoras-inativas-na-listagem.md`
  summary: Rules wildcard ainda expõem dados de construtora inativa (`movimentacoes` aberto a qualquer `signed()` e próprio `construtora_members`), furando o "bloqueio global" pretendido.
  evidence: `firestore.rules:268-270` (fora dos hunks da 12.2); `member(c)`/`activeConstrutora` não governam esses caminhos. Pré-existente, retriado do review original #5.

- source_spec: `_bmad-output/implementation-artifacts/spec-12-2-ocultar-construtoras-inativas-na-listagem.md`
  summary: Sem casos de rules para `loteamentos`/`quadras`/`lotes`/`etapas` de construtora inativa, apesar de o AC citar loteamentos/módulos.
  evidence: o schema top-level é da 13.1 (`security-rules.test.cjs` não referencia as 5 coleções); o gate `member(c)`↔`activeConstrutora` é provado na raiz, em `mat_inativa` e no doc da construtora. Defers correlatos das 13.1/11.2 já registrados acima.

- source_spec: `_bmad-output/implementation-artifacts/spec-12-2-ocultar-construtoras-inativas-na-listagem.md`
  summary: O wiring real de `getUserConstrutoras` (branch dev, decode do cache, `catch permission-denied`, `parent == null`, `rethrow`) não é exercitado por teste.
  evidence: `cachedRead` exige `FirebaseAuth.instance.currentUser`, então testar o repositório depende de mock de Auth (nova dependência, vedada pela frozen) ou de um fake que aplique Rules; a lógica pura (`filtrarConstrutorasAtivas`, `construtoraInacessivel`) está coberta. Considerar seam injetável de auth/cache numa próxima iteração.

- source_spec: `_bmad-output/implementation-artifacts/spec-12-2-ocultar-construtoras-inativas-na-listagem.md`
  summary: O teste de widget de "Minhas Construtoras" é vacuamente verdadeiro para o filtro e o copy de vazio do dev só passou a ter teste na homologação.
  evidence: `app/test/features/construtoras/construtoras_list_screen_test.dart:34-35` afirma ausência de 'Construtora Inativa' sem nunca fornecê-la ao provider; o filtro vive no repositório. Copy dev coberta pelo teste adicionado na homologação.

- source_spec: `_bmad-output/implementation-artifacts/spec-12-2-ocultar-construtoras-inativas-na-listagem.md`
  summary: `dev_construtoras_list_screen.dart` trata `isActive` ausente como inativo (`data['isActive'] == true`), divergindo do default "ausente ⇒ ativo" consolidado na 12.2.
  evidence: `app/lib/src/features/developer/presentation/dev_construtoras_list_screen.dart:127`; arquivo preservado de propósito pela spec (12.1). Construtora legada sem `isActive` aparece como "Inativa" no painel e é escondida pelo filtro de "Ativas".

- source_spec: `_bmad-output/implementation-artifacts/spec-12-2-ocultar-construtoras-inativas-na-listagem.md`
  summary: `npm run test:rules` (garantia server-side da 12.2) não roda no CI; `npm test` executa apenas `unit.cjs`.
  evidence: `.github/workflows/ci.yml:46` roda `npm test`; `test:rules` exige `firebase emulators:exec`. Infra pré-existente (retriado do review original #14).

## Deferred from: code review of spec-2-1-gatilho-extracao (2026-09-27)

Recorte: `2b0f467..HEAD` restrito a `functions-python/`, `firebase.json`, `.github/workflows/ci.yml`, `.gitignore`; 4 camadas. 1 decision-needed, 7 patch, 7 defer, 3 rejeitados.

- source_spec: `_bmad-output/implementation-artifacts/spec-2-1-gatilho-extracao.md`
  summary: `conftest.py` mocka namespaces inteiros (`google`, `firebase_functions`, `firebase_admin`) em `sys.modules`, mascarando erros reais de import/resolução.
  evidence: `functions-python/tests/conftest.py:9-24`; correção exige harness maior; sem defeito de produção demonstrado.
- source_spec: `_bmad-output/implementation-artifacts/spec-2-1-gatilho-extracao.md`
  summary: `requirements.txt` sem versões fixas (`>=`) enquanto `requirements-dev.txt` fixa.
  evidence: `functions-python/requirements.txt:1-4`; higiene de reprodutibilidade, sem regressão demonstrada.
- source_spec: `_bmad-output/implementation-artifacts/spec-2-1-gatilho-extracao.md`
  summary: Filtro de rota valida só prefixo + extensão, sem checar o formato `{userId}/{timestamp}_{filename}` do spec:24.
  evidence: `functions-python/main.py:108-115`; formato será consumido na Story 2.3, não exigido pelos ACs desta story.
- source_spec: `_bmad-output/implementation-artifacts/spec-2-1-gatilho-extracao.md`
  summary: `MAX_FILE_SIZE_BYTES = 50MB` com `memory=MB_512`, sem `timeout_sec` nem guarda de complexidade.
  evidence: `functions-python/main.py:13,89-92`; maybe-false unverified; assentaria com evidência de OOM/truncamento em DXF real de ~50MB.
- source_spec: `_bmad-output/implementation-artifacts/spec-2-1-gatilho-extracao.md`
  summary: `firebase.json` ignora só `__pycache__`, sem `**/__pycache__`/`*.pyc` nem exclusão de `tests/`/dev requirements.
  evidence: `firebase.json:25-32`; bloat de bundle no deploy, sem impacto funcional.
- source_spec: `_bmad-output/implementation-artifacts/spec-2-1-gatilho-extracao.md`
  summary: `extract_dxf_geometries` sem anotação de retorno e devolvendo entidades ezdxf cruas, sem contrato serializável para a Story 2.2.
  evidence: `functions-python/main.py:15,86`; interface entre stories, definida apenas na 2.2.
- source_spec: `_bmad-output/implementation-artifacts/spec-2-1-gatilho-extracao.md`
  summary: `except Exception ... raise` genérico força retry em erros possivelmente determinísticos.
  evidence: `functions-python/main.py:153-155`; semântica de retry do Cloud Functions; avaliar taxonomia de erro junto com o patch de exceções.

## Deferred from: re-review of spec-2-1-gatilho-extracao (2026-09-27)

Recorte: delta de correções (`git diff HEAD` restrito a `functions-python/`, `.gitignore`); 4 camadas. 1 decision-needed, 7 patch, 3 defer, 3 rejeitados.

- source_spec: `_bmad-output/implementation-artifacts/spec-2-1-gatilho-extracao.md`
  summary: Falta teste de propagação de exceção inesperada fora de `(IOError, OSError, DXFError)` em `extract_dxf_geometries`.
  evidence: `functions-python/main.py:21`; caminho hipotético/defensivo; adicionar junto ao teste do ramo `DXFError` quando for tocado.
- source_spec: `_bmad-output/implementation-artifacts/spec-2-1-gatilho-extracao.md`
  summary: `.gitignore` escopado para `functions-python/lib/` deixa `lib/` aninhado (ex.: `pip install -t lib`) sem proteção.
  evidence: `.gitignore:87`; sem impacto no Flutter; a alternativa estreita `!app/lib/` pode ser adotada se necessário.
- source_spec: `_bmad-output/implementation-artifacts/spec-2-1-gatilho-extracao.md`
  summary: `StopIteration` de DXF truncado pode escapar da tupla de exceções e forçar retry.
  evidence: `functions-python/main.py:21`; maybe-false unverified; assentaria com teste alimentando DXF truncado e observando o tipo de exceção real do ezdxf.
- source_spec: `_bmad-output/implementation-artifacts/spec-2-3-heuristica-de-ambiguidades-e-persistencia-do-rascunho-geojson.md`
  summary: Textos exatamente na fronteira de lotes vizinhos podem ser atribuídos a ambos, criando duplicidades.
  evidence: A heurística usa `poly.covers` ou `poly.contains`, permitindo que um ponto compartilhado seja coberto por polígonos múltiplos sem desempate exclusivo.
- source_spec: `_bmad-output/implementation-artifacts/spec-2-3-heuristica-de-ambiguidades-e-persistencia-do-rascunho-geojson.md`
  summary: Não há gravação de status de erro ou progresso caso a Cloud Function falhe na persistência do rascunho.
  evidence: O app cliente fica esperando infinitamente. Fora do escopo da história 2.3, mas afeta a UX e idempotência.
- source_spec: `_bmad-output/implementation-artifacts/spec-2-3-heuristica-de-ambiguidades-e-persistencia-do-rascunho-geojson.md`
  summary: A mudança na ordem de inserção dos lotes órfãos em relation a lotes que falham na conversão não está testada nem amarrada a um contrato.
  evidence: O front-end atualmente não depende de ordem; caso venha a depender (por ex., na lista de exibição para revisão), as features misturarão de forma imprevisível.
- source_spec: `_bmad-output/implementation-artifacts/spec-2-3-heuristica-de-ambiguidades-e-persistencia-do-rascunho-geojson.md`
  summary: Formatações inline nativas de MTEXT (ex.: `\A1;`) não são limpas e viram texto bruto.
  evidence: `str(entity.text)` em MTEXT preserva tags de formatação complexa. Requer parsing de MTEXT do ezdxf.
- source_spec: `_bmad-output/implementation-artifacts/spec-2-3-heuristica-de-ambiguidades-e-persistencia-do-rascunho-geojson.md`
  summary: O limite de documento de 1 MiB do Firestore não tem proteção.
  evidence: Plantas enormes com milhares de polígonos causarão falha rígida de escrita no backend e loops infinitos no listener web.
- source_spec: `_bmad-output/implementation-artifacts/spec-2-3-heuristica-de-ambiguidades-e-persistencia-do-rascunho-geojson.md`
  summary: GeoJSON emitido pode não respeitar as convenções de sentido/ordem de enrolamento do RFC 7946.
  evidence: O exterior e interiors extraídos diretamente do DXF preservam a geometria raw, sem garantia de CCW (counter-clockwise) pro exterior.
- source_spec: `_bmad-output/implementation-artifacts/spec-2-3-heuristica-de-ambiguidades-e-persistencia-do-rascunho-geojson.md`
  summary: Gravação de status de falha (status = error) no Firestore em caso de poison messages para liberar o listener client.
  evidence: A Cloud Function apenas loga o erro e descarta a mensagem fatal para evitar retries. O app web/mobile fica girando eternamente (A6).
- source_spec: `_bmad-output/implementation-artifacts/spec-2-3-heuristica-de-ambiguidades-e-persistencia-do-rascunho-geojson.md`
  summary: Definir contrato e garantir ordenação determinística de lotes órfãos.
  evidence: A lista `lotes_orfaos` preenche misturada dependendo de falhas geométricas na extração vs ausência espacial de quadra (A10).
- source_spec: `_bmad-output/implementation-artifacts/spec-2-3-heuristica-de-ambiguidades-e-persistencia-do-rascunho-geojson.md`
  summary: Tratar limite rígido de 1 MiB de documento do Firestore para GeoJSON muito grandes.
  evidence: GeoJSON de um loteamento gigantesco pode bater o limite facilmente de 1 MiB e falhar na hora do `.set()`, necessitando compressão ou quebra do doc (A23).

- source_spec: none
  summary: Story 3.2: Fluxo Rápido de Correção via Painel Lateral e Teclado
  evidence: Separado da Epic 3 devido ao particionamento de entregáveis múltiplos (Single Goal Standard).
- source_spec: none
  summary: Story 3.3: Gestão de Pendências e Gatilho de Aprovação
  evidence: Separado da Epic 3 devido ao particionamento de entregáveis múltiplos (Single Goal Standard).

- source_spec: `/Users/usuario/obras/_bmad-output/implementation-artifacts/spec-3-2-fluxo-rapido-de-correcao-via-painel-lateral-e-teclado.md`
  summary: Suporte para renderização de buracos (inner rings) em polígonos GeoJSON no canvas.
  evidence: A função createPathForFeature lê exclusivamente coords[0], preenchendo os buracos com a cor principal e os tornando clicáveis indevidamente.
- source_spec: `/Users/usuario/obras/_bmad-output/implementation-artifacts/spec-3-3-gestao-de-pendencias-e-gatilho-de-aprovacao.md`
  summary: Registrar campos de auditoria (ex. updatedAt) no documento do rascunho ao realizar a aprovação.
  evidence: O método `approveDraft` atualmente atualiza apenas o `status`. Outros requisitos de rastreabilidade podem ser necessários no futuro.
- source_spec: `/Users/usuario/obras/_bmad-output/implementation-artifacts/spec-3-3-gestao-de-pendencias-e-gatilho-de-aprovacao.md`
  summary: Mover o código da aprovação do onClick do widget para a lógica de negócio (Controller/Notifier)
  evidence: Requisito arquitetural menor (low); deixado para a futura melhoria se o fluxo ficar mais complexo.


## Deferred from: code review of spec-2-2-algoritmo-espacial-point-in-polygon (2026-09-27)

- **Média — Empate entre quadras sobrepostas de mesma área:** em `9a3d8e1`, `functions-python/geometry_utils.py:115-121`, `min(...area)` escolhe a primeira quadra; inversão da entrada muda o destino do lote. Mantido o adiamento já registrado no Group 4 da spec (política de sobreposição fora do escopo); definir desempate ou representação de ambiguidade antes de implementar. Reproduzido nesta revisão e ainda presente em HEAD.

## Deferred from: code review of spec-importacao-dxf-loteamento (2026-09-29)

- source_spec: `_bmad-output/implementation-artifacts/spec-importacao-dxf-loteamento.md`
  summary: Normalizar unidades (`$INSUNITS`) antes de aplicar `MIN_LOTE_AREA`/`QUADRA_AREA_RATIO` na classificação DXF.
  evidence: O extrator assume metros; um DXF em mm/cm/pés faz símbolos gráficos passarem o limite de 10 u² e virarem lotes. Não demonstrado com upload real fora de metros (severidade média não verificada); settle testando DXF em mm ou checando `$INSUNITS` dos uploads reais.
- source_spec: `_bmad-output/implementation-artifacts/spec-importacao-dxf-loteamento.md`
  summary: Reintroduzir limite de entidades/bytes no extrator DXF (o extrator DWF tinha `MAX_DWF_UNCOMPRESSED_BYTES`/`MAX_GEOJSON_OUTPUT_BYTES`).
  evidence: `MAX_INSERT_DEPTH` limita recursão mas não o total de entidades; upload limitado a 50 MB ainda pode gerar DXF adversário custoso. Não demonstrado (severidade média não verificada); settle medindo tempo/memória com DXF de 50 MB.
- source_spec: `_bmad-output/implementation-artifacts/spec-importacao-dxf-loteamento.md`
  summary: Tratar `DraftPersistenceError` de `_upload_metadata` dentro do handler de `DxfExtractionError` em `functions-python/main.py`.
  evidence: `_upload_metadata(file_data)` pode lançar quando o upload não tem `construtoraId`/`loteamentoName`; no ramo de erro de extração ele escapa e provoca retry em vez de gravar o rascunho `status:'erro'`. Pré-existente (mesma estrutura no código DWF), não introduzido por esta spec.
- source_spec: `_bmad-output/implementation-artifacts/spec-importacao-dxf-loteamento.md`
  summary: Considerar tesselação de `bulge`/arcos em `geometry_utils.get_points_from_entity` para contornos curvos.
  evidence: `LWPOLYLINE` com bulge vira corda e `ARC`/`SPLINE`/`ELLIPSE` são descartados; comportamento pré-existente de `geometry_utils`, não introduzido por esta spec.
- source_spec: `_bmad-output/implementation-artifacts/spec-importacao-dxf-loteamento.md`
  summary: Executar `npm run test:rules` no CI (a suíte de storage rules não roda em nenhum workflow).
  evidence: `.github/workflows/ci.yml` roda apenas `npm test` (`unit.cjs`); os casos de `storage.rules` (incluindo o novo

- source_spec: `_bmad-output/specs/spec-remodelagem-loteamentos-sem-geometria/stories/1-evolucao-modelos-dominio-repositorios-sem-geometria.md`
  summary: Atualizar `firestore.rules` (`quadras`, `lotes`, `etapas`) para usar `existsAfter`/`getAfter` em criações atômicas pai+filho no mesmo `WriteBatch` (atualmente usa `exists`/`get` pré-batch, bloqueando admins não-`dev`).
  evidence: Confirmado em `firestore.rules:197-249`; alterações em `firestore.rules` devem ser delegadas ao subagente `firestore-rules-author` na Story 4 conforme `AGENTS.md` e `stories.yaml`. 7.4 de `loteamentos_drafts_uploads`) só rodam manualmente. Bloqueado por uma falha pré-existente em 8.3 (ver item abaixo).
- source_spec: `_bmad-output/implementation-artifacts/spec-importacao-dxf-loteamento.md`
  summary: Reconciliar o teste 8.3 de storage rules com a regra de logos vigente (`signed()`, sem exigir metadata vazia).
  evidence: O commit `3eb4a43` afrouxou `construtoras/{c}/logos` para `signed()`; o teste 8.3 ainda espera `admin(c)` + `metadata.hasOnly([])` e falha. Pré-existente, fora do escopo do DXF; a decisão de restrição é de segurança e precisa de dono.

## Deferred from: split de spec-importacao-dxf-ponta-a-ponta (2026-09-29)

- source_spec: `_bmad-output/implementation-artifacts/spec-importacao-dxf-ponta-a-ponta.md`
  summary: Melhorar a heurística de associação de nomes do DXF para reduzir features ambíguas.
  evidence: Dividida da spec de importação ponta a ponta por exceder o teto de 1600 tokens. No DXF de referência, 278 de 279 features ficam `ambiguo` porque cotas (`16.00`), áreas (`16,00M²`) e nomes de rua viram candidatos a nome de lote; decisão do usuário: abordagem conservadora (filtrar cota/área/rua e priorizar um inteiro curto) acrescida do uso da cor ACI como sinal lote×quadra.

## Deferred from: code review of spec-aprovacao-dxf-com-ambiguos (2026-09-29)

- source_spec: `_bmad-output/implementation-artifacts/spec-aprovacao-dxf-com-ambiguos.md`
  summary: Associar a quadra `Q-19` no fixture `SEM_COTAS` (rótulo existe, mas nenhum lote recebe `quadra:'Q-19'`).
  evidence: O rótulo `Q-19` casa `QUADRA_REGEX` e existe no DXF, mas o ponto cai num polígono classificado como lote (`_geometry_classification`/`associate_lotes_to_quadras` em `functions-python/dxf_extraction.py` e `geometry_utils.py`), então 244/271 lotes cobrem 22 quadras (Q-01…Q-22) e não Q-23. Corrigir exige alterar a classificação geométrica, vetado pelo intent desta spec ("não alterar a geometria extraída"); settle: melhorar a classificação lote × quadra quando o polígono contém um rótulo `Q-xx`.
- source_spec: `_bmad-output/implementation-artifacts/spec-aprovacao-dxf-com-ambiguos.md`
  summary: Mesclar ou eliminar as quadras de nome vazio na consolidação.
  evidence: O fixture produz 2 features `tipo:'quadra'` sem nome, que viram 2 documentos distintos (mais `Geral`); a spec exigia apenas não abortar, mas a tela de quadras exibirá entradas sem nome. Decisão de produto pendente.

- source_spec: `_bmad-output/implementation-artifacts/spec-importacao-e-extracao-dwf-loteamento.md`
  summary: Escalonar `MIN_LOTE_AREA` e `QUADRA_LABEL_MAX_DISTANCE` conforme a unidade declarada em `(Units '<unidade>' ...)` no extrator DWF.
  evidence: Severidade `medium` não verificada (`maybe-false`); no DWF de referência a matriz `Units` já produz coordenadas em metros, sendo necessário inspecionar pacotes DWF reais exportados em milímetros ou centímetros pelo AutoCAD para confirmar se as coordenadas pós-matriz permanecem fora da escala métrica.
- source_spec: `_bmad-output/implementation-artifacts/spec-importacao-e-extracao-dwf-loteamento.md`
  summary: Filtrar ou isolar seções `ePlot` (`Model` vs `Layout`) quando um pacote DWF contiver múltiplos recursos `application/x-w2d`.
  evidence: Severidade `medium` não verificada (`maybe-false`); o fixture de referência possui apenas a seção `Model`, exigindo amostras reais de DWF multi-prancha para definir a regra de seleção de seção sem descartar plantas válidas.
- source_spec: `_bmad-output/implementation-artifacts/spec-importacao-e-extracao-dwf-loteamento.md`
  summary: Suportar opcodes W2D adicionais como polilinhas de 32 bits (`0x50` `'P'`) e geometrias em formato ASCII estendido (`(PolyLine ...)`, `(Text ...)`).
  evidence: Severidade `medium` não verificada (`maybe-false`); o parser atual falha de forma determinística com `DwfExtractionError` caso encontre opcodes fora do subconjunto `W2D V06.00` do fixture, sendo necessário coletar outros DWFs exportados pelo AutoCAD para verificar se tais opcodes são emitidos na prática.
- source_spec: `_bmad-output/implementation-artifacts/spec-importacao-e-extracao-dwf-loteamento.md`
  summary: Adicionar cobertura de teste de widget para seleção e drag-and-drop de `.dwf` em `LoteamentoImportScreen` abstraindo `DropzoneView` e `FilePicker`.
  evidence: Verificado pelo `verification-gap` (`medium`); `LoteamentoImportScreen` instancia `DropzoneView` (exclusivo Web) e invoca `FilePicker.pickFiles` estaticamente, enquanto a validação do nome e MIME já é exercitada nos testes unitários de `LoteamentosImportRepository`.

- source_spec: `/Users/usuario/obras/_bmad-output/implementation-artifacts/spec-gestao-usuarios-dev.md`
  summary: Implement Auth Blocking Functions or custom claims to revoke stateless Firebase JWT access immediately after permanent user deletion (currently ~1h JWT window remains for `movimentacoes` read and `users/{uid}` self-create because absent `users/{uid}` is treated as active).
  evidence: Verified in `firestore.rules:5,37,278` — inherent to stateless Firebase JWTs while keeping compatibility for absent `users/{uid}`.
- source_spec: `/Users/usuario/obras/_bmad-output/implementation-artifacts/spec-gestao-usuarios-dev.md`
  summary: Refactor pre-existing `_LinkConstrutoraDialog` (active construtoras filter, error state, `'operario'` role) and replace per-rebuild `FutureBuilder` for construtora names in `UserDetailsScreen`.
  evidence: Pre-existing pattern in `app/lib/src/features/developer/presentation/user_details_screen.dart` lines 430-438 and 587-623.
- source_spec: `/Users/usuario/obras/_bmad-output/implementation-artifacts/spec-gestao-usuarios-dev.md`
  summary: Keep `_CreateUserDialog` open on backend failure to preserve form inputs and route `approveAccessRequest` through `DevUsersRepository` with connectivity check.
  evidence: Pre-existing UX/repository split in `app/lib/src/features/developer/presentation/users_list_screen.dart` and `membros_repository.dart:159-168`.
- source_spec: `/Users/usuario/obras/_bmad-output/implementation-artifacts/spec-gestao-usuarios-dev.md`
  summary: Replace `ListTile.trailing` `Row` badges with wrapping layout (`Wrap`) in `UsersListScreen`, avoid mutating `doc.data()` in `allUserMembershipsProvider`, and handle `auth/email-already-exists` in `adminCreateUser`.
  evidence: Pre-existing patterns in `users_list_screen.dart:42,582,668` and `functions/src/index.ts:304`.

- source_spec: `_bmad-output/implementation-artifacts/spec-minhas-construtoras-logo-e-painel-dev-mobile.md`
  summary: Alinhar proporção entre o recorte 1:1 do upload de logo e o card 3:2 (`BoxFit.cover` vs `BoxFit.contain`) em `ConstrutorasListScreen` e `DevConstrutorasListScreen`.
  evidence: Comportamento preexistente (`dev_construtoras_list_screen.dart:318` usa `CropAspectRatio(ratioX: 1, ratioY: 1)` enquanto `construtoras_list_screen.dart` usa `childAspectRatio: 3 / 2` com `BoxFit.cover`); não causado pela mudança e mantido para preservar o preenchimento visual atual das logos 3:2.
- source_spec: `_bmad-output/implementation-artifacts/spec-minhas-construtoras-logo-e-painel-dev-mobile.md`
  summary: Renderizar feedback de toque/hover/foco (`InkWell` / `Ink`) acima da imagem opaca nos cards de construtora em `ConstrutorasListScreen`.
  evidence: Comportamento preexistente (`Card > InkWell > Stack > Image.network`), onde o ripple pintado no `Material` ancestral fica abaixo da imagem opaca; não introduzido pela alteração.
