# Orquestrador: Expansão Global dos Temas Obsidian & Aurora (SIGO)

- **Diretório da iniciativa:** `_bmad-output/planning-artifacts/tema-global-obsidian-aurora/`
- **Documentos base:**
  - [01_design_tokens.md](./01_design_tokens.md) — Tokens oficiais de cor, tipografia, formas e tabela De→Para.
  - [02_architecture_spec.md](./02_architecture_spec.md) — Arquitetura de `ThemeMode` global, shell operacional vs. investidor e compatibilidade de testes.
  - [03_audit_hardcoded_colors.md](./03_audit_hardcoded_colors.md) — Inventário completo de cores hardcoded por módulo.
  - [04_epics_and_stories.md](./04_epics_and_stories.md) — Backlog detalhado (5 Épicos, 14 Stories).
  - [05_checklist_verificacao.md](./05_checklist_verificacao.md) — Script de auditoria, testes por onda e checklist visual.

---

## 1. Visão Geral da Iniciativa

Estender a dupla de temas **Obsidian Private** (modo escuro) e **Aurora Glass** (modo claro) — já implantada na tela de Login e nas 6 telas do Portal do Investidor — para **todo o aplicativo SIGO (`app/`)**, mantendo a separação estrutural de navegação:

- **ERP Operacional (`SigoLayout`):** mantém a sidebar colapsável (`SigoSidebar`) e a barra superior (`SigoTopBar`), reestilizadas com o acabamento Obsidian/Aurora e equipadas com o alternador de tema global.
- **Portal do Investidor (`InvestidorPortalShell`):** mantém a navegação enxuta sem sidebar (Top Header desktop e `NavigationBar` mobile), sincronizado ao mesmo `ThemeMode` global.

---

## 2. Ondas de Execução e Paralelismo Seguro

| Onda | Épico | Stories | Execução | Regra de Concorrência / Dependência |
|---|---|---|---|---|
| **Onda 1** | Épico 1 (Fundação Global) | `THEME-1.1`, `THEME-1.2` | **Sequencial** (`1.1` → `1.2`) | Altera `sigo_theme.dart`, `investidor_theme.dart` e `main.dart`. Base obrigatória para todas as demais ondas. |
| **Onda 2** | Épico 2 (Shell & Comuns) | `THEME-2.1`, `THEME-2.2`, `THEME-2.3` | **Paralelo máx. 2** | Arquivos disjuntos (`sigo_layout/sidebar/breadcrumbs`, `sigo_top_bar/sync/notifications`, `sigo_module_card/empty/error`). Depende da Onda 1. |
| **Onda 3** | Épico 3 (Engenharia & Estoque) | `THEME-3.1`, `THEME-3.2`, `THEME-3.3` | **Paralelo máx. 2** | Cada story atua em pastas `features/*` isoladas (`construtoras`, `obras+diario`, `loteamentos+almoxarifado`). Depende da Onda 2. |
| **Onda 4** | Épico 4 (Financeiro, RH & Qualidade) | `THEME-4.1`, `THEME-4.2`, `THEME-4.3`, `THEME-4.4` | **Paralelo máx. 2** | Pastas `features/*` independentes (`compras+fornecedores+financeiro`, `despesas_adm+custos_360`, `rh`, `epi+validacao`). Depende da Onda 2. |
| **Onda 5** | Épico 5 (Admin Investidor, Dev & QA) | `THEME-5.1`, `THEME-5.2` | **Sequencial** (`5.1` → `5.2`) | `5.1` migra `admin_investidores_screen.dart` + `developer`; `5.2` roda auditoria automatizada, testes de fumaça e `flutter test` completo. |

---

## 3. Escopo de Leitura Enxuto por Story

Para economizar contexto e evitar edições colaterais durante a execução futura:
1. Cada story deve ler **somente**: [01_design_tokens.md](./01_design_tokens.md), [02_architecture_spec.md](./02_architecture_spec.md), os arquivos listados na própria story em [04_epics_and_stories.md](./04_epics_and_stories.md) e os respectivos testes em `app/test/`.
2. Não alterar lógica de domínio, regras Firestore (`firestore.rules`), providers de negócio ou assinaturas de repositórios durante esta migração visual.

---

## 4. Invariantes Técnicos Obrigatórios

1. **Preservar os 786+ testes existentes:**
   - `SigoTheme.extension.lotPausedBg` deve permanecer `#FFF7ED` e `lotDelayedBg` deve permanecer `#FEF2F2` no preset `light` (exigido por `story_3_1_dashboard_test.dart`).
   - `SigoTheme.extension.lotCompleteInk` no preset `light` deve permanecer `#1E40AF` (exigido por `loteamento_summary_card_test.dart:244`).
   - `SigoTheme.lightTheme` continua acessível estaticamente para testes unitários/widget isolados que constroem `MaterialApp(theme: SigoTheme.lightTheme, ...)`.
2. **Não alterar `watermark_service.dart`:** as cores (`Colors.black`, `Colors.white`) desenhadas sobre bytes de fotos de vistoria são independentes do tema da UI.
3. **Sem comentários de rastreio no código Dart:** nunca inserir IDs de story/épico (`THEME-X.Y`) em comentários no código-fonte.
4. **Execução via `bmad-agent-dev` (Amelia):** quando o usuário autorizar o início da implementação, seguir o fluxo `bmad-build` / TDD e validar com `flutter analyze` e `flutter test` ao fim de cada onda.

---

## 5. Rastreamento de Status das Stories

| ID | Épico | Título | Onda | Status |
|---|---|---|---|---|
| `THEME-1.1` | 1 | Evoluir `SigoThemeExtension` e `SigoTheme` com `lightTheme` (Aurora) e `darkTheme` (Obsidian) | 1 | `pending` |
| `THEME-1.2` | 1 | Criar `sigoThemeModeProvider` global, unificar com `investidorThemeModeProvider` e conectar em `main.dart` | 1 | `pending` |
| `THEME-2.1` | 2 | Reestilizar `SigoLayout`, `SigoSidebar` e `SigoBreadcrumbs` para Obsidian/Aurora | 2 | `pending` |
| `THEME-2.2` | 2 | Reestilizar `SigoTopBar` (com alternador de tema, `LoteamentoSwitcher` e `_ChangePasswordDialog`), `SyncIndicator` e `NotificationsButton` | 2 | `pending` |
| `THEME-2.3` | 2 | Migrar `SigoModuleCard`, `SigoEmptyState` e `SigoErrorState` para tokens temáticos | 2 | `pending` |
| `THEME-3.1` | 3 | Migrar `features/construtoras` (listas, membros, sheets, dialogs e `role_chip.dart`) | 3 | `pending` |
| `THEME-3.2` | 3 | Migrar `features/obras` (incluindo `fl_chart`) e `features/diario` | 3 | `pending` |
| `THEME-3.3` | 3 | Migrar `features/loteamentos` (incluindo contraste GeoJSON) e `features/almoxarifado` | 3 | `pending` |
| `THEME-4.1` | 4 | Migrar `features/compras_parcelas`, `features/fornecedores` e `features/financeiro` | 4 | `pending` |
| `THEME-4.2` | 4 | Migrar `features/despesas_adm` e `features/custos_360` | 4 | `pending` |
| `THEME-4.3` | 4 | Migrar `features/rh` (chamadas, apontamento, funcionários, equipes, rateio e custos) | 4 | `pending` |
| `THEME-4.4` | 4 | Migrar `features/epi` e `features/validacao` | 4 | `pending` |
| `THEME-5.1` | 5 | Migrar `admin_investidores_screen.dart`, widgets admin do investidor e `features/developer` | 5 | `pending` |
| `THEME-5.2` | 5 | Auditoria final de cores hardcoded, testes de fumaça Dark/Light globais e validação completa (`flutter analyze` + `flutter test`) | 5 | `pending` |
