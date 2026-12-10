---
title: 'Conectar Vistorias de Qualidade nos Lotes e Painel Consolidado da Obra'
type: 'feature'
created: '2026-12-10'
status: 'in-review'
baseline_commit: 'd3977c3a2b9d548ece8411603a59d46bc3d9c616'
route: 'dispatch'
review_loop_iteration: 0
context:
  - '{project-root}/_bmad-output/specs/spec-5-2-modulo-validacao/SPEC.md'
  - '{project-root}/_bmad-output/implementation-artifacts/spec-13-2-rotas-declarativas-drill-down.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** As telas de vistorias de qualidade por lote (`LoteValidacoesScreen` e `ValidacaoFormScreen`) já existem, mas não possuem nenhum ponto de entrada a partir da hierarquia real **Loteamento → Quadra → Lote** nem do **Painel da Obra**. Além disso, o card *Validação & Qualidade* em `ObraDashboardScreen` e o menu lateral levam apenas para o cadastro corporativo de templates, e `LoteValidacoesScreen` exibe o UUID bruto do lote com botão Voltar apontando para `/obra/:oId`.

**Approach:** Conectar a jornada operacional de vistorias em dois níveis (Opção B): (1) dentro de `LoteDetailScreen` e em `LoteSummaryCard` (com stream única por obra para evitar N+1), além de alinhar rotas hierárquicas, breadcrumbs e exibição do nome real do lote; e (2) criar o painel consolidado `ObraValidacoesScreen` (`/construtoras/:cId/obra/:oId/validacoes`) acessível pelo `ObraDashboardScreen` e `SigoSidebar`, separando operação da obra da gestão corporativa de templates.

## Boundaries & Constraints

**Always:**
- Delegar obrigatoriamente qualquer alteração em `firestore.rules` ao subagente `firestore-rules-author`.
- Usar `context.sigoTheme` (`SigoThemeExtension`) para todas as cores e badges; zero cores hardcoded.
- Manter retrocompatibilidade das rotas legadas (`obra/:oId/lotes/:loteId/validacoes`, `/nova`, `/:validacaoId`) e dos construtores existentes de `LoteValidacoesScreen`, `ValidacaoFormScreen` e `LoteSummaryCard`.
- Garantir fallback seguro quando `Firebase.apps.isEmpty` ou `GoRouterState.maybeOf(context) == null` em testes unitários/de widget.
- Respeitar RBAC (`validacao`, alias `qualidade`, `obraAdmin`, `admin` e `trustedDev`) via `normalizeModule`.

**Never:**
- Nunca fazer queries N+1 por lote na grade de `LotesListScreen` ou em `ObraValidacoesScreen`; usar stream única de `collectionGroup('validacoes')` filtrada por `construtoraId` e `obraId`.
- Nunca alterar o schema de documentos de `validacao_templates` ou `validacoes` nem permitir exclusão física de vistorias.
- Nunca quebrar ou remover o acesso corporativo a `Templates de Validação` na seção da construtora em `SigoSidebar`.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|---|---|---|---|
| Resumo de qualidade do lote | Lote com 1+ reprovada e 1 aprovada | `status = reprovado`, contabiliza `naoConformidadesAtivasCount` | Lista vazia retorna `semVistorias` |
| Precedência de status | Sem reprovadas, com `reaberto` e `pendente` | Prioridade: `reprovado > reaberto > pendente > aprovado > semVistorias` | Fallback determinístico |
| Grade de quadra sem N+1 | Quadra com N lotes e vistorias na obra | `LotesListScreen` assina 1 stream da obra e repassa `LoteQualidadeResumo?` ao card | Loading/erro no stream de vistorias não bloqueia cards |
| Navegação hierárquica de vistoria | Acesso via `.../lotes/:loteId/validacoes` | Exibe nome real do lote, `SigoBreadcrumbs` e botão Voltar para `.../lotes/:loteId/detalhes` | Se `loteId` não carregar, fallback para `Lote: $loteId` |
| Acesso ao painel da obra | Clique em *Validação & Qualidade* no dashboard/sidebar | Abre `ObraValidacoesScreen` com KPIs clicáveis, filtros e botão *Templates* | Sem módulo `validacao`/`qualidade`, card oculto e rota bloqueada por `AccessGuard` |
| Widget test isolado | `LoteValidacoesScreen` em `MaterialApp` sem `GoRouter`/Firebase | Renderiza sem exceção de `GoRouterState.of` ou `FirebaseFirestore.instance` | Guarda com `GoRouterState.maybeOf` e `Firebase.apps.isEmpty` |

</frozen-after-approval>

## Code Map

- `firestore.rules` -- Regras atuais de `validacoes` em `construtoras/{c}/obras/{o}/lotes/{l}/validacoes/{v}` (linhas 179–187); adicionar regra de leitura `collectionGroup` via `firestore-rules-author`.
- `firestore.indexes.json` -- Índices Firestore; adicionar índice `COLLECTION_GROUP` em `validacoes` (`construtoraId` ASC, `obraId` ASC).
- `app/lib/src/features/validacao/domain/validacao_vistoria.dart` -- Modelos `ValidacaoVistoria`, `ValidacaoStatus`, `ItemRespondido`.
- `app/lib/src/features/validacao/data/validacao_repository.dart` -- `ValidacaoRepository` e `loteVistoriasStreamProvider`; reutilizar `cachedList`.
- `app/lib/src/features/lotes/data/lote_repository.dart` -- `watchLoteProvider` e `watchLotesProvider`; adicionar leitura por lista de `loteamentoIds` em chunks (seguindo `loteamento_summary_provider.dart`).
- `app/lib/src/features/obras/presentation/current_permissions_provider.dart` -- `effectiveLoteamentoObraIdProvider` e `construtoraPermissionProvider`.
- `app/lib/src/features/validacao/routing/validacao_routes.dart` -- `ValidacaoPaths` e `validacaoRoutes`; adicionar rota da obra e exportar `loteNestedValidacaoRoutes`.
- `app/lib/src/features/lotes/routing/lotes_routes.dart` -- Aninhar `...loteNestedValidacaoRoutes` dentro de `:loteId`.
- `app/lib/src/common_widgets/sigo_breadcrumbs.dart` -- `SigoBreadcrumbs`; suportar segmento `validacoes` e link de `lotes/:loteId` para `/detalhes`.
- `app/lib/src/features/validacao/presentation/lote_validacoes_screen.dart` -- `LoteValidacoesScreen`; evoluir título, breadcrumbs, retorno e parâmetros opcionais.
- `app/lib/src/features/validacao/presentation/validacao_form_screen.dart` -- `ValidacaoFormScreen`; parametrizar rota de retorno e exibir nome do lote.
- `app/lib/src/features/lotes/presentation/lote_detail_screen.dart` -- `LoteDetailScreen`; inserir card de Validação & Qualidade após `_buildChecklistEtapasCard`.
- `app/lib/src/features/lotes/presentation/lote_summary_card.dart` -- `LoteSummaryCard`; receber `qualidadeResumo` opcional para selo de alerta.
- `app/lib/src/features/lotes/presentation/lotes_list_screen.dart` -- `LotesListScreen`; consumir `obraVistoriasStreamProvider`.
- `app/lib/src/features/obras/presentation/obra_dashboard_screen.dart` -- `ObraDashboardScreen` (linha 173–180); apontar card para `ValidacaoPaths.obraValidacoesFor`.
- `app/lib/src/common_widgets/sigo_sidebar.dart` -- Seção da obra e seção da construtora (linha 452–465).

## Tasks & Acceptance

**Execution:**
- [x] `firestore.rules` -- Delegar ao subagente `firestore-rules-author` a inclusão de `match /{path=**}/validacoes/{v}` permitindo `allow read` para `dev()`, `admin(resource.data.construtoraId)` ou `obraMember(resource.data.construtoraId, resource.data.obraId)` -- Habilita consulta consolidada por obra com isolamento multi-tenant.
- [x] `firestore.indexes.json` -- Adicionar índice `COLLECTION_GROUP` para `validacoes` (`construtoraId` ASC, `obraId` ASC) -- Suporta `watchVistoriasObra` no Firestore.
- [x] `app/lib/src/features/validacao/domain/validacao_resumo.dart` -- Criar enum `LoteQualidadeStatus`, classe `LoteQualidadeResumo` e funções puras `calcularResumoQualidadeLote` e `agruparResumoQualidadePorLote` -- Centraliza regra de precedência e contadores sem duplicação.
- [x] `app/lib/src/features/validacao/data/validacao_repository.dart` -- Adicionar `watchVistoriasObra` (`collectionGroup('validacoes')` com `cachedList`) e `obraVistoriasStreamProvider` -- Fornece stream única de qualidade por obra.
- [x] `app/lib/src/features/lotes/data/lote_repository.dart` -- Adicionar método/provider `watchLotesPorLoteamentosProvider` em chunks `whereIn` -- Permite ao painel da obra listar também lotes sem vistorias.
- [x] `app/lib/src/features/validacao/routing/validacao_routes.dart` + `app/lib/src/features/lotes/routing/lotes_routes.dart` + `app/lib/src/common_widgets/sigo_breadcrumbs.dart` -- Adicionar rota `obra/:oId/validacoes`, aninhar `loteNestedValidacaoRoutes` sob `:loteId` resolvendo `effectiveObraId`, manter rotas legadas e atualizar breadcrumbs -- Alinha navegação com drill-down atual.
- [x] `app/lib/src/features/validacao/presentation/lote_validacoes_screen.dart` + `app/lib/src/features/validacao/presentation/validacao_form_screen.dart` -- Aceitar `loteamentoId`/`quadraId` opcionais, exibir nome real do lote com fallback seguro, usar breadcrumbs condicionais e retornar à rota correta -- Elimina UUID bruto e retorno quebrado.
- [x] `app/lib/src/features/lotes/presentation/lote_detail_screen.dart` + `lote_summary_card.dart` + `lotes_list_screen.dart` -- Adicionar card *Validação & Qualidade* no detalhe do lote e selo de alerta de reprovação/reinspeção no card da quadra via stream única da obra -- Dá acesso direto às vistorias no fluxo do canteiro.
- [x] `app/lib/src/features/validacao/presentation/obra_validacoes_screen.dart` + `obra_dashboard_screen.dart` + `sigo_sidebar.dart` -- Criar painel consolidado da obra (KPIs clicáveis, busca, filtro por disciplina, ordenação por criticidade, botão *Templates*) e conectá-lo ao dashboard e sidebar da obra -- Separa operação da obra da gestão de templates.
- [x] `app/test/validacao_resumo_test.dart` + `app/test/validacao_presentation_test.dart` -- Cobrir matriz de I/O (precedência do resumo, `LoteValidacoesScreen`, `LoteSummaryCard`, `LoteDetailScreen` e `ObraValidacoesScreen`) -- Garante 100% dos cenários verificados.

**Acceptance Criteria:**
- Given um lote com permissão `validacao`, when o usuário abre `LoteDetailScreen`, then vê o card *Validação & Qualidade* com status consolidado, últimas vistorias e botões *Ver Vistorias* e *Nova Vistoria* abrindo o fluxo hierárquico do lote.
- Given um lote com vistoria `reprovado` ou `reaberto`, when o usuário visualiza a grade da quadra em `LotesListScreen`, then o `LoteSummaryCard` exibe o selo de alerta correspondente sem executar queries por lote.
- Given um usuário com acesso ao módulo `validacao` na obra, when clica em *Validação & Qualidade* no `ObraDashboardScreen` ou `SigoSidebar`, then abre `ObraValidacoesScreen` com lotes ordenados por criticidade, filtros funcionais e acesso secundário a *Templates*.

## Implementation Notes

- `firestore.rules` (linhas 561–572): regra `match /{path=**}/validacoes/{v}` já aplicada e validada por `firestore-rules-author` (`firebase_validate_security_rules`: `OK: No errors detected.`). Não alterar `firestore.rules` diretamente.
- Implementação Flutter + `firestore.indexes.json` concluída: `validacao_resumo.dart`, `ValidacaoTemplate.formatarDisciplina`, `watchVistoriasObra` / `obraVistoriasStreamProvider`, `watchLotesPorLoteamentos` / `watchLotesPorLoteamentosProvider`, `obraValidacoes` + `loteNestedValidacaoRoutes`, `SigoBreadcrumbs.maybeStateOf`, normalização de módulo `qualidade` em `AccessGuard`, evolução de `LoteValidacoesScreen`, `ValidacaoFormScreen`, `LoteDetailScreen`, `LoteSummaryCard`, `LotesListScreen`, nova `ObraValidacoesScreen` e conexões em `ObraDashboardScreen` e `SigoSidebar`.
- Nota operacional: o novo índice `COLLECTION_GROUP` em `firestore.indexes.json` precisa ser implantado via `firebase deploy --only firestore:indexes` no projeto Firebase antes de uso em produção.

## Spec Change Log

## Review Triage Log

| Origem | Achado | Veredicto | Evidência / Destino |
|---|---|---|---|
| edge-case / blind | Erro parcial de chunk suprimido em `LoteRepository.watchLotesPorLoteamentos` | `medium` | `patch` — `lote_repository.dart` só chama `addError` quando `resultsByChunk.isEmpty`, engolindo falhas de um chunk quando outro já emitiu dados. |
| edge-case / blind | Métodos de escrita em `LoteRepository` usam `_firestore!` / `_etapaRepository!` sem guarda explícita | `false` | Rejeitado: já falha ruidosamente (`TypeError`) se chamado com `_firestore == null`, cenário não alcançável com Firebase inicializado em produção. |
| edge-case / blind | Métodos de escrita em `ValidacaoRepository` usam `_firestore!` sem guarda explícita | `false` | Rejeitado: já falha ruidosamente se chamado com `_firestore == null`; em produção `Firebase.apps.isNotEmpty`. |
| edge-case / blind / verif-gap | Membro central (`construtora_members`) com `validacao`/`qualidade` sem `ObraMember` vê sidebar/card mas é bloqueado por `AccessGuard(obraId)` e `firestore.rules` | `high` | `patch` — `sigo_sidebar.dart` (`canObraValidacao`) e `lote_detail_screen.dart` (`canValidacao`) incluíram `centralModules`, divergindo de `ObraDashboardScreen`, `AccessGuard(obraId)` e `firestore.rules:180,570` que exigem `admin(c)` ou `obraMember(c,o)`. |
| edge-case / blind | Fallback prematuro `effectiveObraId ?? loteamentoId` em `LotesListScreen` e `LoteDetailScreen`, e assinatura incondicional de `obraVistoriasStreamProvider` para usuário só-`lotes` | `high` | `patch` — Dispara query com `obraId` errado durante loading ou sem permissão em `validacoes`, causando `permission-denied` e `clearReadCache(uid)` em `read_cache.dart:148`. |
| edge-case / blind | Erros e loading de `loteamentosAsync` / `lotesAsync` ignorados em `ObraValidacoesScreen` | `medium` | `patch` — `obra_validacoes_screen.dart` cai para `[widget.obraId]` enquanto carrega e oculta erros de lotes/loteamentos exibindo estado vazio enganoso. |
| edge-case | KPI "Sem Vistoria" zera quando filtro de disciplina está ativo em `ObraValidacoesScreen` | `low` | Rejeitado: comportamento intencional de listar apenas lotes com vistorias da disciplina selecionada; custo de alterar sem especificação supera o impacto. |
| edge-case / blind | `TextField` sem controller e `DropdownButtonFormField` com `initialValue` não limpam UI ao clicar "Limpar filtros" ou redimensionar tela | `medium` | `patch` — Em `obra_validacoes_screen.dart`, `_termoBusca` e `_disciplinaFiltro` resetam no estado, mas os widgets mantêm o texto/seleção visual antigos. |
| blind | Botão Voltar de `LoteValidacoesScreen` leva inspetor sem módulo `lotes` para `AccessDeniedScreen` | `medium` | `patch` — `_backRoute` sempre aponta para `.../lotes/:loteId/detalhes` (protegido por `module: 'lotes'`); deve cair para `obraValidacoesFor` quando usuário não tiver `lotes`. |
| blind | Botão `Templates` em `ObraValidacoesScreen` visível para membro só-da-obra (bloqueado por `AccessGuard` da construtora) | `medium` | `patch` — `ValidacaoPaths.templates` exige acesso no nível construtora; ocultar botão quando usuário não tiver permissão corporativa de `validacao`. |
| blind | Pill do cabeçalho em `LoteDetailScreen` mostra "Sem vistorias" durante loading/erro e `take(3)` não indica lista truncada | `low` | `patch` — Omitir/ajustar badge antes de `hasValue` e exibir contagem quando `vistorias.length > 3`. |
| blind / verif-gap | `sigo_sidebar.dart` ignora `allowedModules` em `construtoraModules` e inconsistências menores de rótulo (`Reaberto` vs `Re-inspeção`, desempate por data) | `low` | `patch` em `sigo_sidebar.dart` usando `normalizeRawModules`; rejeitado para rótulo `Reaberto` (nome canônico de `ValidacaoStatus`). |
| verif-gap | Falta de testes de regras Firestore para `collectionGroup('validacoes')` em `functions/test/security-rules.test.cjs` | `medium` | `patch` — Adicionar testes positivos/negativos de leitura `collectionGroup('validacoes')` em `functions/test/security-rules.test.cjs`. |
| verif-gap | Filtro de disciplina (`obra_validacoes_disciplina_filter`) e "Limpar filtros" sem testes em `validacao_presentation_test.dart` | `medium` | `patch` — Adicionar asserções de dropdown de disciplina e limpeza de filtros em `validacao_presentation_test.dart`. |
| verif-gap | Rota hierárquica `nestedEditarValidacao` (`validacaoId != null`) e clique em lote de `ObraValidacoesScreen` sem testes | `medium` | `patch` — Adicionar teste abrindo vistoria existente pela árvore hierárquica e drill-down a partir de `ObraValidacoesScreen`. |
| verif-gap | Casos `/obra/:oId/validacoes` e `/obra/:oId/lotes/:loteId/validacoes` sem testes em `sigo_breadcrumbs_test.dart` | `low` | `patch` — Adicionar os dois casos em `sigo_breadcrumbs_test.dart`. |

## Verification

**Commands:**
- `cd app && flutter analyze` -- expected: 0 issues / 0 warnings.
- `cd app && flutter test test/validacao_modulo_test.dart test/validacao_resumo_test.dart test/validacao_presentation_test.dart` -- expected: todos os testes passando.
- `cd app && flutter test` -- expected: sem regressões em rotas, lotes, dashboard e sidebar.
