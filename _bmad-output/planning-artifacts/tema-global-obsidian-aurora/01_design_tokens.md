---
name: SIGO — Design Tokens Globais (Obsidian Private + Aurora Glass)
status: ready-for-implementation
updated: 2026-12-04
description: Contrato visual unificado para estender os modos Obsidian Private (Dark) e Aurora Glass (Light) a todo o ERP operacional e Portal do Investidor.
colors:
  aurora-surface-base: '#F4F7FB'
  aurora-surface-raised: '#FFFFFF'
  aurora-surface-elevated: '#EBF1F8'
  aurora-ink-primary: '#0A2540'
  aurora-ink-secondary: '#475569'
  aurora-ink-disabled: '#64748B'
  aurora-sidebar: '#0A2540'
  aurora-sidebar-ink: '#FFFFFF'
  aurora-sidebar-muted: '#CBD5E1'
  aurora-header-start: '#0A2540'
  aurora-header-end: '#0E355A'
  aurora-action-blue: '#0284C7'
  aurora-action-hover: '#0369A1'
  aurora-action-pressed: '#075985'
  aurora-brand-blue: '#0EA5E9'
  aurora-brand-gold: '#00B894'
  aurora-focus-light: '#0284C7'
  aurora-focus-sidebar: '#38BDF8'
  aurora-focus-header: '#FFFFFF'
  aurora-border-control: '#64748B'
  aurora-border-hairline: '#DCE5F0'
  aurora-danger: '#DC2626'
  aurora-lot-on-time-bg: '#F0FDF4'
  aurora-lot-on-time-ink: '#166534'
  aurora-lot-delayed-bg: '#FEF2F2'
  aurora-lot-delayed-ink: '#991B1B'
  aurora-lot-paused-bg: '#FFF7ED'
  aurora-lot-paused-ink: '#9A3412'
  aurora-lot-complete-bg: '#E0F2FE'
  aurora-lot-complete-ink: '#1E40AF'
  obsidian-surface-base: '#090D16'
  obsidian-surface-raised: '#111827'
  obsidian-surface-elevated: '#161F30'
  obsidian-ink-primary: '#F8FAFC'
  obsidian-ink-secondary: '#CBD5E1'
  obsidian-ink-disabled: '#94A3B8'
  obsidian-sidebar: '#070A12'
  obsidian-sidebar-ink: '#F8FAFC'
  obsidian-sidebar-muted: '#94A3B8'
  obsidian-header-start: '#0D1322'
  obsidian-header-end: '#070A12'
  obsidian-action-blue: '#D4AF37'
  obsidian-action-hover: '#E5C158'
  obsidian-action-pressed: '#B59024'
  obsidian-brand-blue: '#60A5FA'
  obsidian-brand-gold: '#E5C158'
  obsidian-focus-light: '#D4AF37'
  obsidian-focus-sidebar: '#D4AF37'
  obsidian-focus-header: '#F8FAFC'
  obsidian-border-control: '#334155'
  obsidian-border-hairline: '#1F2937'
  obsidian-danger: '#F87171'
  obsidian-lot-on-time-bg: '#1F34D399'
  obsidian-lot-on-time-ink: '#34D399'
  obsidian-lot-delayed-bg: '#24F87171'
  obsidian-lot-delayed-ink: '#F87171'
  obsidian-lot-paused-bg: '#24FBBF24'
  obsidian-lot-paused-ink: '#FBBF24'
  obsidian-lot-complete-bg: '#2460A5FA'
  obsidian-lot-complete-ink: '#60A5FA'
typography:
  tabular-figures: Obrigatório em valores monetários (R$), percentuais, quantidades de estoque, horas e prazos.
rounded:
  card-obsidian: 16px
  card-aurora: 16px
  dialog: 16px
  input: 12px
  button: 12px
  chip: 999px
---

# 01 — Design Tokens Globais (`SigoThemeExtension`)

## 1. Presets Oficiais (`lightExtension` e `darkExtension`)

O `SigoThemeExtension` existente em `app/lib/src/design_system/sigo_theme.dart` passa a expor dois presets completos — **Aurora Glass (Light)** e **Obsidian Private (Dark)** — mantendo todos os campos atuais e adicionando apenas os tokens necessários para superfícies elevadas e semântica em modo escuro:

- **Novos campos recomendados em `SigoThemeExtension`:**
  - `bool isDark`
  - `Color surfaceElevated` (`#EBF1F8` em Aurora / `#161F30` em Obsidian)
  - `Color borderAccent` (`#590EA5E9` em Aurora / `#61D4AF37` em Obsidian)
  - `Color onAccent` (`#FFFFFF` em Aurora / `#090D16` em Obsidian)
  - `Color infoBg` / `Color infoInk` (além de `lotOnTime*`, `lotPaused*`, `lotDelayed*`, `lotComplete*`)

### Compatibilidade Obrigatória com Testes Existentes

| Token (`SigoTheme.extension.*`) | Valor Light (Aurora) | Motivo da Trava |
|---|---|---|
| `lotPausedBg` | `#FFF7ED` | Verificado em `story_3_1_dashboard_test.dart:158, 182, 208` |
| `lotDelayedBg` | `#FEF2F2` | Verificado em `story_3_1_dashboard_test.dart:232` |
| `lotCompleteInk` | `#1E40AF` | Verificado em `loteamento_summary_card_test.dart:244` |
| `lotOnTimeBg` | `#F0FDF4` | Consistência de status em cards de lote e obra |

---

## 2. Tabela Prática "De → Para" (Migração de Cores Hardcoded)

Ao migrar qualquer tela ou widget do ERP, **nunca** manter literais fixos de claro/escuro. Substituir conforme o mapeamento abaixo:

| Padrão Antigo (Hardcoded) | Substituição Temática (`SigoThemeExtension` / `ThemeData`) |
|---|---|
| `Colors.white` (fundo de card, sheet ou dialog) | `sigo.surfaceRaised` ou `Theme.of(context).colorScheme.surface` |
| `Colors.grey[50]`, `Colors.grey[100]`, `Color(0xFFF8FAFC)` | `sigo.surfaceBase` (fundo de página) ou `sigo.surfaceElevated` (bloco interno) |
| `Colors.grey[200]`, `Colors.grey[300]`, `Color(0xFFE2E8F0)`, `Colors.black12` | `sigo.borderHairline` |
| `Colors.black87`, `Colors.black`, `Color(0xFF0F172A)` | `sigo.inkPrimary` |
| `Colors.grey[600]`, `Colors.grey[700]`, `Colors.black54`, `Color(0xFF475569)` | `sigo.inkSecondary` |
| `Colors.grey[400]`, `Colors.grey[500]`, `Color(0xFF94A3B8)` | `sigo.inkDisabled` |
| `Colors.blue[...]`, `Colors.indigo[...]`, `Color(0xFF1565C0)` | `sigo.actionBlue` (para texto/ícone em ação) ou `sigo.lotCompleteBg`/`lotCompleteInk` |
| `Colors.green[...]`, `Color(0xFF16A34A)`, `Color(0xFF166534)` | `sigo.lotOnTimeBg` (fundo) + `sigo.lotOnTimeInk` (texto/ícone) |
| `Colors.orange[...]`, `Colors.amber[...]`, `Color(0xFFEA580C)` | `sigo.lotPausedBg` (fundo) + `sigo.lotPausedInk` (texto/ícone) |
| `Colors.red[...]`, `Color(0xFFDC2626)`, `Color(0xFF991B1B)` | `sigo.lotDelayedBg` (fundo) + `sigo.lotDelayedInk` / `sigo.danger` |
| `Colors.white` dentro de botão primário (`ElevatedButton`/`FilledButton`) | `sigo.onAccent` (preto `#090D16` sobre dourado `#D4AF37` no Obsidian; branco sobre `#0284C7` no Aurora) |

---

## 3. Contraste, Tipografia e Gráficos (`fl_chart`)

1. **Contraste WCAG AA (`>= 4.5:1` texto normal):**
   - No **Obsidian Dark**, botões primários dourados (`#D4AF37`) **devem** usar texto escuro (`onAccent: #090D16`), nunca texto branco.
   - Textos secundários e rótulos em cards escuros devem usar `#CBD5E1` (`inkSecondary`) ou `#94A3B8` (`inkDisabled`) apenas para textos auxiliares/ícones.
   - Em badges semânticos no modo escuro, combinar fundo translúcido (`alpha 0.14–0.18`), borda sutil (`alpha 0.35`) e texto claro de alta luminância (`#34D399`, `#FBBF24`, `#F87171`, `#60A5FA`) + ícone.
2. **Tipografia Numérica (`tabularFigures`):**
   - Aplicar `fontFeatures: [FontFeature.tabularFigures()]` em valores de orçamento, parcelas de compras, despesas ADM, apontamento/custos de RH, quantidades de almoxarifado e visão 360.
3. **Gráficos (`fl_chart` em `obras_list_screen.dart`):**
   - Eixos, grades (`FlGridData`) e tooltips (`BarTouchTooltipData` / `LineTouchTooltipData`) devem ler `sigo.borderHairline`, `sigo.inkSecondary`, `sigo.surfaceElevated` e `sigo.inkPrimary`, evitando tooltips claros com texto branco no modo escuro.
4. **Canvas GeoJSON (`loteamentos`):**
   - Fundo do viewport do mapa e legendas devem adaptar-se a `sigo.surfaceBase` / `sigo.surfaceRaised`, mantendo contraste mínimo entre preenchimento dos lotes e linhas de contorno nos dois modos.
