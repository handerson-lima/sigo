---
name: SIGO — Portal do Investidor & Login (Obsidian Private + Aurora Glass)
status: final
updated: 2026-12-04
description: Contrato visual exclusivo para a tela de Login unificada e para as 6 telas do Portal do Investidor, separado do tema operacional SigoTheme.
colors:
  obsidian-surface-base: '#090D16'
  obsidian-surface-raised: '#111827'
  obsidian-surface-elevated: '#161F30'
  obsidian-border-hairline: '#1F2937'
  obsidian-border-accent: '#61D4AF37'
  obsidian-hero-start: '#0D1322'
  obsidian-hero-end: '#070A12'
  obsidian-hero-glow-primary: '#38D4AF37'
  obsidian-hero-glow-secondary: '#1F34D399'
  obsidian-ink-primary: '#F8FAFC'
  obsidian-ink-secondary: '#CBD5E1'
  obsidian-ink-muted: '#94A3B8'
  obsidian-accent-primary: '#D4AF37'
  obsidian-accent-secondary: '#E5C158'
  obsidian-on-accent: '#090D16'
  obsidian-positive-bg: '#1F34D399'
  obsidian-positive-ink: '#34D399'
  obsidian-warning-bg: '#24FBBF24'
  obsidian-warning-ink: '#FBBF24'
  obsidian-danger-bg: '#24F87171'
  obsidian-danger-ink: '#F87171'
  obsidian-info-bg: '#2460A5FA'
  obsidian-info-ink: '#60A5FA'
  aurora-surface-base: '#F4F7FB'
  aurora-surface-raised: '#FFFFFF'
  aurora-surface-elevated: '#EBF1F8'
  aurora-border-hairline: '#DCE5F0'
  aurora-border-accent: '#590EA5E9'
  aurora-hero-start: '#0A2540'
  aurora-hero-end: '#0E355A'
  aurora-hero-glow-primary: '#590EA5E9'
  aurora-hero-glow-secondary: '#4700B894'
  aurora-ink-primary: '#0A2540'
  aurora-ink-secondary: '#475569'
  aurora-ink-muted: '#64748B'
  aurora-accent-primary: '#0284C7'
  aurora-accent-secondary: '#00B894'
  aurora-on-accent: '#FFFFFF'
  aurora-positive-bg: '#D1FAE5'
  aurora-positive-ink: '#059669'
  aurora-warning-bg: '#FFF7ED'
  aurora-warning-ink: '#9A3412'
  aurora-danger-bg: '#FEF2F2'
  aurora-danger-ink: '#991B1B'
  aurora-info-bg: '#E0F2FE'
  aurora-info-ink: '#0284C7'
typography:
  family: Tipografia padrão do sistema com FontFeature.tabularFigures() obrigatório em valores monetários, percentuais e prazos.
  hero-title:
    font-size: 32px
    line-height: 38px
    font-weight: 700
  section-title:
    font-size: 20px
    line-height: 28px
    font-weight: 700
  card-title:
    font-size: 16px
    line-height: 22px
    font-weight: 700
  body:
    font-size: 14px
    line-height: 20px
    font-weight: 400
  caption:
    font-size: 12px
    line-height: 16px
    font-weight: 500
rounded:
  obsidian-card: 16px
  aurora-card: 20px
  input: 12px
  button: 12px
  pill: 999px
spacing:
  page-desktop-x: 32px
  page-mobile-x: 16px
  section-gap: 24px
  card-padding: 20px
  control-height: 48px
components:
  - InvestidorThemeExtension
  - InvestidorThemeScope
  - InvestidorThemeToggleButton
  - InvestidorAtmosphericBackdrop
  - InvestidorPortalShell
  - AporteCountdownCard
---

# DESIGN.md — Portal do Investidor & Novo Login (SIGO)

## 1. Brand & Style

O **Portal do Investidor** e a **Tela de Login** do SIGO possuem linguagem visual própria e independente do ERP operacional (`SigoTheme`). A experiência combina dois modos complementares:

- **Obsidian Private (Modo Escuro — padrão):** estética *private wealth* de alto impacto à primeira vista, com fundo noturno `#090D16`, degraus de luminância `#111827` e `#161F30`, filetes arquitetônicos em ouro champanhe `#D4AF37` e indicadores de rendimento em verde esmeralda `#34D399`.
- **Aurora Glass (Modo Claro):** estética *fintech* luminosa com canvas gelo `#F4F7FB`, cabeçalho imersivo em safira-petróleo `#0A2540 → #0E355A` com brilho atmosférico ciano `#0EA5E9` / menta `#00B894` e cartões elevados de `20px`.

## 2. Colors

Todos os tokens são encapsulados em `InvestidorThemeExtension` e aplicados via `InvestidorThemeScope` sem alterar `SigoThemeExtension`:

- **Obsidian Private (`obsidianDark`):**
  - Superfícies: `surfaceBase #090D16`, `surfaceRaised #111827`, `surfaceElevated #161F30`
  - Texto: `inkPrimary #F8FAFC`, `inkSecondary #CBD5E1`, `inkMuted #94A3B8`
  - Acento: `accentPrimary #D4AF37`, `accentSecondary #E5C158`, `onAccent #090D16`
  - Semântica: positivo `#34D399`, alerta `#FBBF24`, erro `#F87171`, info `#60A5FA`
- **Aurora Glass (`auroraLight`):**
  - Superfícies: `surfaceBase #F4F7FB`, `surfaceRaised #FFFFFF`, `surfaceElevated #EBF1F8`
  - Hero: `heroStart #0A2540` → `heroEnd #0E355A`, brilhos `#0EA5E9` e `#00B894`
  - Texto: `inkPrimary #0A2540`, `inkSecondary #475569`, `inkMuted #64748B`
  - Semântica: `warningBg #FFF7ED` / `warningInk #9A3412`, `dangerBg #FEF2F2` / `dangerInk #991B1B`, positivo `#059669`, info `#0284C7`

## 3. Typography

- **Números Tabulares (`tabularFigures`):** obrigatório em todos os valores em `R$`, taxas de retorno `%`, contadores regressivos de vencimento e contagens de etapas (`8 de 12`).
- **Hierarquia Clara:** contraste acentuado entre rótulos auxiliares (`12px`, `inkMuted`) e valores patrimoniais (`24–32px`, `w700`).

## 4. Layout & Spacing

- **Desktop (`>= 900px`):** largura máxima centrada (`1200px`), navegação horizontal superior no `InvestidorPortalShell` (zero sidebar ERP) e grades em 2 colunas nas telas de Login, Cadastro, Dashboard, Obra & Marcos e Documentos.
- **Mobile (`< 900px`):** padding lateral `16px`, hero compacto e `NavigationBar` inferior com alvos mínimos de `48dp`.

## 5. Elevation & Depth

- **Obsidian:** profundidade construída por degraus de luminância (`#090D16` → `#111827` → `#161F30`) e bordas `1px` (`borderHairline` / `borderAccent`), evitando sombras pesadas.
- **Aurora:** cabeçalho escuro imersivo com faixa patrimonial em sobreposição (*overlap*) e cartões brancos com borda `#DCE5F0` e elevação suave.

## 6. Shapes

- `16px` nos cartões Obsidian; `20px` nos cartões Aurora; `12px` em campos e botões; `999px` em badges de status e pílulas de navegação.

## 7. Components

- `InvestidorThemeScope` & `InvestidorThemeToggleButton`: alternância instantânea entre Obsidian (Dark) e Aurora (Light).
- `InvestidorAtmosphericBackdrop`: fundo vetorial geométrico exclusivo (grade arquitetônica dourada em Obsidian; curvas e anéis ciano-menta em Aurora).
- `InvestidorPortalShell`: casca de navegação própria do investidor (Top Header Desktop + AppBar/NavigationBar Mobile).
- `AporteCountdownCard`: cartão patrimonial do aporte com progresso físico, badge regressivo e CTA para acompanhamento da obra.

## 8. Do's and Don'ts

- **Do:** manter contraste >= 4.5:1 usando `#CBD5E1` para textos secundários sobre `#111827`/`#161F30`, e sempre parear cor + ícone + rótulo textual em status.
- **Don't:** nunca usar `SigoLayout` ou a sidebar `#082344` nas rotas de investidor; nunca exibir botões sociais desabilitados no Login; nunca aplicar `InvestidorTheme` em `AdminInvestidoresScreen`.
