# 03 — Auditoria Real de Cores Hardcoded (`app/lib/src/`)

Inventário gerado diretamente sobre `app/lib/src/` (excluindo arquivos gerados `*.g.dart`), contabilizando ocorrências de `Colors.(white|black|grey|blue|indigo|slate|amber|red|green|orange)` e `Color(0x...)`.

---

## 1. Resumo por Área

| Área / Módulo | Arquivos | Arquivos c/ Hits | Ocorrências | Status / Observação |
|---|---:|---:|---:|---|
| `features/rh` | 28 | 13 | 140 | Pendente (Onda 4 — `THEME-4.3`) |
| `features/validacao` | 8 | 4 | 110 | Pendente (Onda 4 — `THEME-4.4`) |
| `features/investidor` | 24 | 11 | 107 | 55 em `investidor_theme.dart` (tokens); 23 em admin (`THEME-5.1`); telas investidor já temáticas |
| `features/compras_parcelas` | 11 | 5 | 99 | Pendente (Onda 4 — `THEME-4.1`) |
| `features/despesas_adm` | 9 | 5 | 95 | Pendente (Onda 4 — `THEME-4.2`) |
| `features/developer` | 7 | 4 | 91 | Pendente (Onda 5 — `THEME-5.1`) |
| `features/epi` | 9 | 4 | 60 | Pendente (Onda 4 — `THEME-4.4`) |
| `features/custos_360` | 8 | 3 | 44 | Pendente (Onda 4 — `THEME-4.2`) |
| `features/construtoras` | 19 | 10 | 43 | Pendente (Onda 3 — `THEME-3.1`) |
| `features/fornecedores` | 8 | 3 | 42 | Pendente (Onda 4 — `THEME-4.1`) |
| `common_widgets` | 9 | 5 | 29 | Pendente (Onda 2 — `THEME-2.1` a `2.3`) |
| `design_system` | 1 | 1 | 29 | Definições de paleta em `sigo_theme.dart` (`THEME-1.1`) |
| `features/almoxarifado` | 9 | 3 | 28 | Pendente (Onda 3 — `THEME-3.3`) |
| `features/loteamentos` | 13 | 6 | 24 | Pendente (Onda 3 — `THEME-3.3`) |
| `sync` | 8 | 1 | 18 | Pendente (Onda 2 — `THEME-2.2`) |
| `features/notifications` | 2 | 1 | 12 | Pendente (Onda 2 — `THEME-2.2`) |
| `features/financeiro` | 6 | 1 | 10 | Pendente (Onda 4 — `THEME-4.1`) |
| `features/authentication` | 6 | 1 | 9 | Overlays brancos translúcidos em `login_screen.dart` (já temático) |
| `features/obras` | 10 | 3 | 8 | Pendente (Onda 3 — `THEME-3.2`, inclui `fl_chart`) |
| `features/diario` | 9 | 2 | 4 | Pendente (Onda 3 — `THEME-3.2`) |
| `common` | 5 | 1 | 3 | Exceção legítima (`watermark_service.dart` sobre foto) |
| `core`, `routing`, `equipes`, `etapas`, `lotes`, `quadras` | 25 | 0 | 0 | Limpos |

---

## 2. Lista Completa Arquivo por Arquivo

### Shell Operacional, Design System & Infraestrutura UI
- `29` — `design_system/sigo_theme.dart` *(definições de paleta — `THEME-1.1`)*
- `18` — `sync/sync_indicator.dart` *(`THEME-2.2`)*
- `17` — `common_widgets/sigo_top_bar.dart` *(`THEME-2.2`)*
- `12` — `features/notifications/presentation/notifications_button.dart` *(`THEME-2.2`)*
- `6` — `common_widgets/sigo_sidebar.dart` *(`THEME-2.1`)*
- `4` — `common_widgets/sigo_module_card.dart` *(`THEME-2.3`)*
- `1` — `common_widgets/sigo_empty_state.dart` *(`THEME-2.3`)*
- `1` — `common_widgets/sigo_error_state.dart` *(`THEME-2.3`)*

### Módulos de Engenharia, Obras & Estoque (Onda 3)
- `features/construtoras` (`THEME-3.1`):
  - `12` — `features/construtoras/presentation/widgets/role_chip.dart`
  - `8` — `features/construtoras/presentation/member_detalhe_sheet.dart`
  - `8` — `features/construtoras/presentation/widgets/member_row.dart`
  - `6` — `features/construtoras/presentation/widgets/obra_vinculo_row.dart`
  - `4` — `features/construtoras/presentation/membros_screen.dart`
  - `1` — `features/construtoras/presentation/add_membro_dialog.dart`
  - `1` — `features/construtoras/presentation/construtoras_list_screen.dart`
  - `1` — `features/construtoras/presentation/widgets/atribuir_obra_dialog.dart`
  - `1` — `features/construtoras/presentation/widgets/trocar_cargo_dialog.dart`
  - `1` — `features/construtoras/presentation/widgets/trocar_papel_dialog.dart`
- `features/obras` e `features/diario` (`THEME-3.2`):
  - `4` — `features/obras/presentation/obras_list_screen.dart` *(inclui `fl_chart`)*
  - `2` — `features/obras/presentation/access_denied_screen.dart`
  - `2` — `features/obras/presentation/obra_dashboard_screen.dart`
  - `3` — `features/diario/presentation/diario_details_dialog.dart`
  - `1` — `features/diario/presentation/add_diario_screen.dart`
- `features/loteamentos` e `features/almoxarifado` (`THEME-3.3`):
  - `7` — `features/loteamentos/presentation/loteamento_draft_review_screen.dart`
  - `5` — `features/loteamentos/presentation/loteamento_import_screen.dart`
  - `4` — `features/loteamentos/presentation/loteamento_canvas_screen.dart`
  - `4` — `features/loteamentos/presentation/widgets/geojson_canvas_widget.dart`
  - `3` — `features/loteamentos/presentation/loteamento_processing_screen.dart`
  - `1` — `features/loteamentos/presentation/widgets/lote_correcao_panel.dart`
  - `19` — `features/almoxarifado/presentation/stock_history_screen.dart`
  - `5` — `features/almoxarifado/presentation/movimentacao_screen.dart`
  - `4` — `features/almoxarifado/presentation/almoxarifado_list_screen.dart`

### Módulos Financeiros, RH, EPI & Qualidade (Onda 4)
- `features/compras_parcelas`, `features/fornecedores`, `features/financeiro` (`THEME-4.1`):
  - `48` — `features/compras_parcelas/presentation/compra_detalhes_screen.dart`
  - `18` — `features/compras_parcelas/presentation/compras_list_screen.dart`
  - `17` — `features/compras_parcelas/presentation/compra_form_screen.dart`
  - `10` — `features/compras_parcelas/presentation/widgets/receber_materiais_dialog.dart`
  - `6` — `features/compras_parcelas/presentation/widgets/liquidar_parcela_dialog.dart`
  - `30` — `features/fornecedores/presentation/fornecedores_list_screen.dart`
  - `8` — `features/fornecedores/presentation/fornecedor_form_screen.dart`
  - `4` — `features/fornecedores/presentation/widgets/fornecedor_autocomplete_field.dart`
  - `10` — `features/financeiro/presentation/financeiro_list_screen.dart`
- `features/despesas_adm` e `features/custos_360` (`THEME-4.2`):
  - `31` — `features/despesas_adm/presentation/widgets/despesa_card.dart`
  - `24` — `features/despesas_adm/presentation/despesa_adm_details_screen.dart`
  - `19` — `features/despesas_adm/presentation/despesas_adm_list_screen.dart`
  - `11` — `features/despesas_adm/presentation/despesa_adm_form_screen.dart`
  - `10` — `features/despesas_adm/presentation/despesa_liquidar_dialog.dart`
  - `22` — `features/custos_360/presentation/visao_360_custos_screen.dart`
  - `19` — `features/custos_360/presentation/lote_custo_detalhe_screen.dart`
  - `3` — `features/custos_360/presentation/widgets/cubo_custo_card.dart`
- `features/rh` (`THEME-4.3`):
  - `46` — `features/rh/presentation/funcionarios_list_screen.dart`
  - `13` — `features/rh/presentation/chamadas_list_screen.dart`
  - `13` — `features/rh/presentation/widgets/apontamento_worker_card.dart`
  - `12` — `features/rh/presentation/funcionario_form_screen.dart`
  - `11` — `features/rh/presentation/widgets/rateio_lotes_sheet.dart`
  - `8` — `features/rh/presentation/equipes_dialog.dart`
  - `8` — `features/rh/presentation/widgets/resumo_custos_chamada_dialog.dart`
  - `7` — `features/rh/presentation/chamada_form_screen.dart`
  - `7` — `features/rh/presentation/widgets/chamada_sticky_bottom_bar.dart`
  - `6` — `features/rh/presentation/equipe_form_dialog.dart`
  - `3` — `features/rh/presentation/widgets/chamada_audit_timeline_dialog.dart`
  - `3` — `features/rh/presentation/widgets/chamada_form_view.dart`
  - `3` — `features/rh/presentation/widgets/retificacao_chamada_dialog.dart`
- `features/epi` e `features/validacao` (`THEME-4.4`):
  - `24` — `features/epi/presentation/entrega_epi_screen.dart`
  - `19` — `features/epi/presentation/catalogo_epis_screen.dart`
  - `11` — `features/epi/presentation/colaborador_epis_tab.dart`
  - `6` — `features/epi/presentation/epi_form_dialog.dart`
  - `50` — `features/validacao/presentation/validacao_form_screen.dart`
  - `38` — `features/validacao/presentation/lote_validacoes_screen.dart`
  - `17` — `features/validacao/presentation/templates_list_screen.dart`
  - `5` — `features/validacao/presentation/template_form_dialog.dart`

### Admin Investidores & Painel Dev (Onda 5)
- `features/investidor` (admin) e `features/developer` (`THEME-5.1`):
  - `17` — `features/investidor/presentation/screens/admin_investidores_screen.dart`
  - `3` — `features/investidor/presentation/widgets/auditoria_doc_drawer.dart`
  - `3` — `features/investidor/presentation/widgets/cadastrar_investidor_dialog.dart`
  - `46` — `features/developer/presentation/users_list_screen.dart`
  - `19` — `features/developer/presentation/dev_construtoras_list_screen.dart`
  - `19` — `features/developer/presentation/user_details_screen.dart`
  - `7` — `features/developer/presentation/user_admin_dialogs.dart`

---

## 3. Exceções Legítimas (Não Migrar)

| Arquivo | Ocorrências | Justificativa |
|---|---:|---|
| `common/services/watermark_service.dart` | 3 | Renderiza carimbo/texto diretamente sobre bytes de foto (exige fundo escuro/texto branco fixo para legibilidade sobre imagem). |
| `design_system/sigo_theme.dart` | 29 | Arquivo definidor dos tokens de paleta (`lightExtension` e `darkExtension`). |
| `features/investidor/presentation/theme/investidor_theme.dart` | 55 | Arquivo definidor dos tokens `obsidianDark` e `auroraLight`. |
| `features/investidor/presentation/widgets/investidor_portal_shell.dart` & telas do investidor | — | Ocorrências residuais referem-se apenas a `Colors.white.withValues(...)` sobre o hero escuro ou `Colors.transparent` / botões de erro específicos. |
| Camada vetorial de polígonos em `geojson_canvas_widget.dart` | 4 | Cores semânticas do mapa precisam garantir contraste contra o canvas em ambos os modos (ajustar apenas o fundo do canvas/bordas neutras). |
