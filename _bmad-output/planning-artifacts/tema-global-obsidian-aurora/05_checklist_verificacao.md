# 05 — Checklist de Verificação, Auditoria e QA Global

## 1. Script de Auditoria de Cores Hardcoded

Executar após cada onda para acompanhar a redução de cores fixas até restarem apenas as exceções documentadas em [03_audit_hardcoded_colors.md](./03_audit_hardcoded_colors.md):

```bash
python3 -c '
import pathlib, re
root = pathlib.Path("/Users/usuario/obras/app/lib/src")
pat = re.compile(r"(Colors\.(white|black|grey|blue|indigo|slate|amber|red|green|orange)\b|Color\(0x[0-9A-Fa-f]{8}\))")
for p in sorted(root.rglob("*.dart")):
    if p.name.endswith(".g.dart"):
        continue
    rel = str(p.relative_to(root))
    hits = len(pat.findall(p.read_text()))
    if hits > 0:
        print(f"{hits:3d} | {rel}")
'
```

---

## 2. Comandos de Validação por Onda

Todos os comandos devem ser executados em `/Users/usuario/obras/app`:

- **Onda 1 (Fundação):**
  ```bash
  flutter analyze lib/main.dart lib/src/design_system lib/src/features/investidor
  flutter test test/auth_initialization_widget_test.dart test/features/investidor/investidor_theme_and_login_test.dart test/features/investidor/story_3_1_dashboard_test.dart test/src/features/loteamentos/presentation/loteamento_summary_card_test.dart
  ```
- **Onda 2 (Shell & Comuns):**
  ```bash
  flutter test test/sigo_top_bar_test.dart test/sigo_sidebar_test.dart test/sigo_sidebar_collapsed_test.dart test/sigo_breadcrumbs_test.dart test/sync_indicator_test.dart test/notifications_and_access_requests_test.dart test/src/common_widgets/
  ```
- **Onda 3 (Engenharia & Estoque):**
  ```bash
  flutter test test/features/construtoras test/obras_lotes_crud_test.dart test/access_guard_test.dart test/src/features/loteamentos/ test/stock_recebimento_test.dart test/stock_saida_test.dart test/stock_ajuste_test.dart test/stock_estorno_test.dart
  ```
- **Onda 4 (Financeiro, RH, EPI & Qualidade):**
  ```bash
  flutter test test/compras_presentation_test.dart test/fornecedores_presentation_test.dart test/despesas_adm_presentation_test.dart test/custos_360_presentation_test.dart test/rh_chamada_test.dart test/rh_cadastro_test.dart test/rh_custos_apropriacao_test.dart test/rh_equipes_hub_test.dart test/chamada_form_screen_test.dart test/epi_modulo_test.dart test/validacao_presentation_test.dart test/validacao_modulo_test.dart
  ```
- **Onda 5 (Fechamento Global):**
  ```bash
  flutter analyze
  flutter test
  ```

---

## 3. Checklist de Inspeção Visual (Obsidian Dark & Aurora Light)

Validar manualmente ou via testes de widget nos dois modos (`ThemeMode.dark` e `ThemeMode.light`) e em 3 larguras (`360px`, `800px`, `1280px`):

- [ ] **Contraste de texto e rótulos:** nenhum texto cinza claro sobre fundo branco nem texto escuro sobre `#090D16` / `#111827`.
- [ ] **Botões primários:** no Obsidian, texto `#090D16` sobre dourado `#D4AF37` (nunca texto branco sobre dourado); no Aurora, texto branco sobre `#0284C7`.
- [ ] **Inputs e Dropdowns:** fundo `surfaceElevated`, placeholder legível, menu aberto do `DropdownButtonFormField` / `PopupMenuButton` com fundo escuro no Obsidian.
- [ ] **Dialogs, Bottom Sheets e SnackBars:** borda `borderHairline` visível, título e ações com contraste adequado.
- [ ] **Badges e Chips semânticos:** todos combinam fundo + texto legível + ícone/rótulo textual (não dependem só de cor).
- [ ] **Gráficos (`fl_chart`):** linhas de grade, labels dos eixos e tooltips legíveis no modo escuro.
- [ ] **Canvas GeoJSON (`loteamentos`):** polígonos e rótulos de quadras/lotes bem contrastados no modo escuro e no claro.
- [ ] **Sincronia entre ambientes:** alternar tema na `SigoTopBar`, no Login ou no Portal do Investidor reflete imediatamente em todo o app.
- [ ] **Responsividade:** zero `RenderFlex` overflow em `360x800`, `800x600` e `1280x800`.

---

## 4. Definition of Done (DoD)

1. Todas as 14 stories em [00_orchestrator.md](./00_orchestrator.md) com status `done`.
2. Script de auditoria sem ocorrências fora das exceções legítimas em [03_audit_hardcoded_colors.md](./03_audit_hardcoded_colors.md).
3. `flutter analyze` sem novos avisos ou erros nos arquivos tocados.
4. `flutter test` completo com 100% de aprovação.
