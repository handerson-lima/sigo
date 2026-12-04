# 04 — Épicos e Stories de Implementação

Este backlog organiza a aplicação completa dos temas **Obsidian Private (Dark)** e **Aurora Glass (Light)** e do acabamento visual unificado a todo o SIGO em **5 Épicos** e **14 Stories**, executáveis em 5 ondas incrementais e sempre testáveis.

---

## Épico 1 — Fundação Global de Temas (`ThemeData` + `ThemeMode`)

### `THEME-1.1` — Evoluir `SigoThemeExtension` e `SigoTheme` com presets Aurora (Light) e Obsidian (Dark)
- **Onda:** 1 | **Dependências:** Nenhuma
- **Objetivo:** Expandir `app/lib/src/design_system/sigo_theme.dart` para fornecer `SigoTheme.lightTheme` (Aurora Glass) e `SigoTheme.darkTheme` (Obsidian Private) completos, incluindo `cardTheme`, `dialogTheme`, `bottomSheetTheme`, `popupMenuTheme`, `snackBarTheme`, `dataTableTheme`, `chipTheme` e `inputDecorationTheme`.
- **Arquivos:**
  - `app/lib/src/design_system/sigo_theme.dart`
- **Critérios de Aceitação (ACs):**
  1. `SigoTheme.lightExtension` adota a paleta Aurora Glass mantendo `lotPausedBg: #FFF7ED`, `lotDelayedBg: #FEF2F2` e `lotCompleteInk: #1E40AF`.
  2. `SigoTheme.darkExtension` adota integralmente a paleta Obsidian Private (`surfaceBase #090D16`, `surfaceRaised #111827`, `surfaceElevated #161F30`, acento `#D4AF37`, `onAccent #090D16`).
  3. `SigoTheme.extension` continua apontando para `lightExtension` para retrocompatibilidade dos testes.
  4. `SigoTheme.lightTheme` e `SigoTheme.darkTheme` configuram `Brightness` e temas globais de `Card`, `Dialog`, `InputDecoration`, `ElevatedButton`, `FilledButton`, `OutlinedButton` e `SnackBar`.
- **Verificação:** `flutter analyze` + testes de `loteamento_summary_card_test.dart` e `story_3_1_dashboard_test.dart`.

### `THEME-1.2` — Unificar `sigoThemeModeProvider` global e conectar em `main.dart`
- **Onda:** 1 | **Dependências:** `THEME-1.1`
- **Objetivo:** Promover o estado `ThemeMode` para o nível raiz da aplicação e sincronizá-lo com `investidorThemeModeProvider`.
- **Arquivos:**
  - Novo: `app/lib/src/design_system/sigo_theme_mode_provider.dart` (provider + `SigoThemeToggleButton`)
  - `app/lib/main.dart`
  - `app/lib/src/features/investidor/presentation/theme/investidor_theme.dart`
- **Critérios de Aceitação (ACs):**
  1. `MyApp` em `main.dart` configura `theme: SigoTheme.lightTheme`, `darkTheme: SigoTheme.darkTheme` e `themeMode: ref.watch(sigoThemeModeProvider)` (padrão `ThemeMode.dark`).
  2. Alternar o tema no Login, no Portal do Investidor ou na `SigoTopBar` atualiza o mesmo `ThemeMode` global.
  3. `SigoThemeToggleButton` suporta modo completo e compacto (para mobile).
- **Verificação:** `flutter test test/auth_initialization_widget_test.dart test/features/investidor/investidor_theme_and_login_test.dart`.

---

## Épico 2 — Shell Operacional & Componentes Compartilhados

### `THEME-2.1` — Reestilizar `SigoLayout`, `SigoSidebar` e `SigoBreadcrumbs`
- **Onda:** 2 | **Dependências:** `THEME-1.2`
- **Objetivo:** Aplicar o visual Obsidian/Aurora na casca lateral de navegação do ERP operacional.
- **Arquivos:**
  - `app/lib/src/common_widgets/sigo_layout.dart`
  - `app/lib/src/common_widgets/sigo_sidebar.dart`
  - `app/lib/src/common_widgets/sigo_breadcrumbs.dart`
- **Critérios de Aceitação (ACs):**
  1. `SigoSidebar` usa `sigo.sidebar`, `sigo.sidebarInk`, `sigo.sidebarMuted`, `sigo.focusSidebar` e borda hairline no modo escuro, removendo fallbacks hardcoded incompatíveis.
  2. `SigoBreadcrumbs` usa cores do tema para links ativos, separadores e item atual.
  3. Zero regressões em textos de menu, rotas e colapso de sidebar.
- **Verificação:** `flutter test test/sigo_sidebar_test.dart test/sigo_sidebar_collapsed_test.dart test/sigo_breadcrumbs_test.dart`.

### `THEME-2.2` — Reestilizar `SigoTopBar`, `SyncIndicator` e `NotificationsButton`
- **Onda:** 2 | **Dependências:** `THEME-1.2`
- **Objetivo:** Integrar o alternador de tema na `SigoTopBar` e migrar `LoteamentoSwitcher`, `_ChangePasswordDialog`, `SyncIndicator` e `NotificationsButton` para os tokens do tema.
- **Arquivos:**
  - `app/lib/src/common_widgets/sigo_top_bar.dart`
  - `app/lib/src/sync/sync_indicator.dart`
  - `app/lib/src/features/notifications/presentation/notifications_button.dart`
- **Critérios de Aceitação (ACs):**
  1. `SigoTopBar` exibe `SigoThemeToggleButton` (compacto em viewports estreitos) sem causar `RenderFlex` overflow.
  2. `LoteamentoSwitcher` (dropdown na barra) e `_ChangePasswordDialog` usam `sigo.surfaceRaised`/`surfaceElevated` e `sigo.inkPrimary`.
  3. `SyncIndicator` e `NotificationsButton` (badge + popover/dialog) ficam legíveis nos modos Obsidian e Aurora.
- **Verificação:** `flutter test test/sigo_top_bar_test.dart test/sync_indicator_test.dart test/notifications_and_access_requests_test.dart`.

### `THEME-2.3` — Migrar `SigoModuleCard`, `SigoEmptyState` e `SigoErrorState`
- **Onda:** 2 | **Dependências:** `THEME-1.2`
- **Objetivo:** Remover cores fixas (`Colors.white`, `Colors.black87`, `Colors.grey[400]`) dos widgets comuns de cartão e estados.
- **Arquivos:**
  - `app/lib/src/common_widgets/sigo_module_card.dart`
  - `app/lib/src/common_widgets/sigo_empty_state.dart`
  - `app/lib/src/common_widgets/sigo_error_state.dart`
- **Critérios de Aceitação (ACs):**
  1. `SigoModuleCard` usa `sigo.surfaceRaised`, borda `sigo.borderHairline`, ícone em destaque (`sigo.actionBlue` / `sigo.brandGold`) e título em `sigo.inkPrimary`.
  2. `SigoEmptyState` e `SigoErrorState` respeitam contraste AA em Obsidian e Aurora.
- **Verificação:** `flutter test test/src/common_widgets/`.

---

## Épico 3 — Engenharia, Obras e Estoque

### `THEME-3.1` — Migrar `features/construtoras`
- **Onda:** 3 | **Dependências:** `THEME-2.1`, `THEME-2.2`, `THEME-2.3`
- **Objetivo:** Migrar as 10 telas/widgets de construtoras e membros (43 ocorrências) para `SigoThemeExtension`.
- **Arquivos:**
  - `app/lib/src/features/construtoras/presentation/construtoras_list_screen.dart`
  - `app/lib/src/features/construtoras/presentation/membros_screen.dart`
  - `app/lib/src/features/construtoras/presentation/member_detalhe_sheet.dart`
  - `app/lib/src/features/construtoras/presentation/add_membro_dialog.dart`
  - `app/lib/src/features/construtoras/presentation/widgets/role_chip.dart`
  - `app/lib/src/features/construtoras/presentation/widgets/member_row.dart`
  - `app/lib/src/features/construtoras/presentation/widgets/obra_vinculo_row.dart`
  - `app/lib/src/features/construtoras/presentation/widgets/atribuir_obra_dialog.dart`
  - `app/lib/src/features/construtoras/presentation/widgets/trocar_cargo_dialog.dart`
  - `app/lib/src/features/construtoras/presentation/widgets/trocar_papel_dialog.dart`
- **Critérios de Aceitação (ACs):** Zero cores literais fixas de claro/escuro nos arquivos listados; `RoleChip` com contraste validado nos dois modos.
- **Verificação:** `flutter test test/features/construtoras`.

### `THEME-3.2` — Migrar `features/obras` (com `fl_chart`) e `features/diario`
- **Onda:** 3 | **Dependências:** `THEME-2.1`, `THEME-2.2`, `THEME-2.3`
- **Objetivo:** Adaptar telas de obras (incluindo gráficos `fl_chart`) e diário de loteamento (12 ocorrências totais).
- **Arquivos:**
  - `app/lib/src/features/obras/presentation/obras_list_screen.dart`
  - `app/lib/src/features/obras/presentation/obra_dashboard_screen.dart`
  - `app/lib/src/features/obras/presentation/access_denied_screen.dart`
  - `app/lib/src/features/diario/presentation/add_diario_screen.dart`
  - `app/lib/src/features/diario/presentation/diario_details_dialog.dart`
- **Critérios de Aceitação (ACs):** Gráficos `fl_chart` legíveis em fundo Obsidian (`#090D16` / `#111827`) e Aurora (`#F4F7FB` / `#FFFFFF`), incluindo eixos, legendas e tooltips.
- **Verificação:** `flutter test test/obras_lotes_crud_test.dart test/access_guard_test.dart`.

### `THEME-3.3` — Migrar `features/loteamentos` e `features/almoxarifado`
- **Onda:** 3 | **Dependências:** `THEME-2.1`, `THEME-2.2`, `THEME-2.3`
- **Objetivo:** Adaptar importação/canvas/revisão de loteamentos (24 ocorrências) e estoque/movimentações de almoxarifado (28 ocorrências).
- **Arquivos:**
  - `app/lib/src/features/loteamentos/presentation/loteamento_canvas_screen.dart`
  - `app/lib/src/features/loteamentos/presentation/loteamento_draft_review_screen.dart`
  - `app/lib/src/features/loteamentos/presentation/loteamento_import_screen.dart`
  - `app/lib/src/features/loteamentos/presentation/loteamento_processing_screen.dart`
  - `app/lib/src/features/loteamentos/presentation/widgets/geojson_canvas_widget.dart`
  - `app/lib/src/features/loteamentos/presentation/widgets/lote_correcao_panel.dart`
  - `app/lib/src/features/almoxarifado/presentation/almoxarifado_list_screen.dart`
  - `app/lib/src/features/almoxarifado/presentation/movimentacao_screen.dart`
  - `app/lib/src/features/almoxarifado/presentation/stock_history_screen.dart`
- **Critérios de Aceitação (ACs):** Tabelas de rascunho DXF, canvas GeoJSON e histórico de movimentações de estoque com contraste correto nos dois temas.
- **Verificação:** `flutter test test/src/features/loteamentos/ test/stock_recebimento_test.dart test/stock_saida_test.dart test/stock_ajuste_test.dart test/stock_estorno_test.dart`.

---

## Épico 4 — Financeiro, Compras, RH, EPI e Qualidade

### `THEME-4.1` — Migrar `features/compras_parcelas`, `features/fornecedores` e `features/financeiro`
- **Onda:** 4 | **Dependências:** `THEME-2.1`, `THEME-2.2`, `THEME-2.3`
- **Objetivo:** Migrar compras/parcelas (99 hits), fornecedores (42 hits) e financeiro (10 hits), aplicando `tabularFigures` em valores monetários.
- **Arquivos:**
  - `app/lib/src/features/compras_parcelas/presentation/*.dart` e `widgets/*.dart` (5 arquivos)
  - `app/lib/src/features/fornecedores/presentation/*.dart` e `widgets/*.dart` (3 arquivos)
  - `app/lib/src/features/financeiro/presentation/financeiro_list_screen.dart`
- **Critérios de Aceitação (ACs):** Status de parcelas, modais de liquidação/recebimento e autocomplete de fornecedores adaptados a Dark e Light.
- **Verificação:** `flutter test test/compras_presentation_test.dart test/fornecedores_presentation_test.dart`.

### `THEME-4.2` — Migrar `features/despesas_adm` e `features/custos_360`
- **Onda:** 4 | **Dependências:** `THEME-2.1`, `THEME-2.2`, `THEME-2.3`
- **Objetivo:** Migrar despesas administrativas (95 hits) e Visão 360 de Custos (44 hits), preservando legibilidade de cards e cubos de custo com `tabularFigures`.
- **Arquivos:**
  - `app/lib/src/features/despesas_adm/presentation/*.dart` (5 arquivos)
  - `app/lib/src/features/custos_360/presentation/*.dart` e `widgets/cubo_custo_card.dart` (3 arquivos)
- **Critérios de Aceitação (ACs):** `despesa_card.dart`, `cubo_custo_card.dart` e detalhamento de custos por lote 100% temáticos em Obsidian e Aurora.
- **Verificação:** `flutter test test/despesas_adm_presentation_test.dart test/custos_360_presentation_test.dart`.

### `THEME-4.3` — Migrar `features/rh`
- **Onda:** 4 | **Dependências:** `THEME-2.1`, `THEME-2.2`, `THEME-2.3`
- **Objetivo:** Migrar os 13 arquivos de apresentação de RH (140 ocorrências — maior módulo do projeto).
- **Arquivos:**
  - `funcionarios_list_screen.dart`, `funcionario_form_screen.dart`, `chamadas_list_screen.dart`, `chamada_form_screen.dart`, `equipes_dialog.dart`, `equipe_form_dialog.dart` e os 7 widgets em `features/rh/presentation/widgets/` (`apontamento_worker_card.dart`, `rateio_lotes_sheet.dart`, `resumo_custos_chamada_dialog.dart`, `chamada_sticky_bottom_bar.dart`, `chamada_audit_timeline_dialog.dart`, `chamada_form_view.dart`, `retificacao_chamada_dialog.dart`).
- **Critérios de Aceitação (ACs):** Barra sticky inferior, cards de apontamento diário, bottom sheet de rateio e timeline de retificações totalmente adaptados ao modo escuro e claro.
- **Verificação:** `flutter test test/rh_chamada_test.dart test/rh_cadastro_test.dart test/rh_custos_apropriacao_test.dart test/rh_equipes_hub_test.dart test/chamada_form_screen_test.dart`.

### `THEME-4.4` — Migrar `features/epi` e `features/validacao`
- **Onda:** 4 | **Dependências:** `THEME-2.1`, `THEME-2.2`, `THEME-2.3`
- **Objetivo:** Migrar controle de EPIs (60 hits) e módulo de validação/vistorias (110 hits).
- **Arquivos:**
  - `app/lib/src/features/epi/presentation/*.dart` (4 arquivos)
  - `app/lib/src/features/validacao/presentation/*.dart` (4 arquivos)
- **Critérios de Aceitação (ACs):** Checklists de vistoria, badges de conformidade/reprovação e fichas de EPI adaptados a Obsidian e Aurora.
- **Verificação:** `flutter test test/epi_modulo_test.dart test/validacao_presentation_test.dart test/validacao_modulo_test.dart`.

---

## Épico 5 — Admin Investidores, Painel Dev & QA Global

### `THEME-5.1` — Migrar `admin_investidores_screen.dart`, widgets admin do investidor e `features/developer`
- **Onda:** 5 | **Dependências:** `THEME-2.1`, `THEME-2.2`, `THEME-2.3`
- **Objetivo:** Integrar a visão administrativa de investidores (mantendo `SigoLayout`) e o painel Dev (91 hits) ao novo visual Obsidian/Aurora.
- **Arquivos:**
  - `app/lib/src/features/investidor/presentation/screens/admin_investidores_screen.dart`
  - `app/lib/src/features/investidor/presentation/widgets/auditoria_doc_drawer.dart`
  - `app/lib/src/features/investidor/presentation/widgets/cadastrar_investidor_dialog.dart`
  - `app/lib/src/features/investidor/presentation/widgets/novo_aporte_dialog.dart`
  - `app/lib/src/features/investidor/presentation/widgets/publicar_marco_dialog.dart`
  - `app/lib/src/features/investidor/presentation/widgets/renovar_aporte_dialog.dart`
  - `app/lib/src/features/developer/presentation/*.dart` (4 arquivos)
- **Critérios de Aceitação (ACs):** Drawer de auditoria KYC, dialogs de aporte/marco e tabelas administrativas do painel dev legíveis e coesas em Dark e Light.
- **Verificação:** `flutter test test/features/investidor test/features/developer`.

### `THEME-5.2` — Auditoria Final, Testes de Fumaça Dark/Light e Validação Global
- **Onda:** 5 | **Dependências:** Todas as stories anteriores
- **Objetivo:** Garantir zero regressões, zero cores hardcoded fora das exceções documentadas e validação de telas representativas nos dois temas e em múltiplos viewports.
- **Arquivos:**
  - Novo: `app/test/design_system/global_theme_smoke_test.dart`
- **Critérios de Aceitação (ACs):**
  1. Auditoria automatizada (`05_checklist_verificacao.md`) reporta **0 ocorrências** fora da lista de exceções legítimas.
  2. `global_theme_smoke_test.dart` valida alternância `ThemeMode.dark` ↔ `ThemeMode.light` via `SigoTopBar` e renderização sem `RenderFlex` overflow em `360x800` e `1280x800`.
  3. `flutter analyze` sem erros e `flutter test` (suíte completa) com **100% de aprovação**.
