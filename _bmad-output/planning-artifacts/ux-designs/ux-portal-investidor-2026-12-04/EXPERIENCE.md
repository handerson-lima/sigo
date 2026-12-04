---
name: SIGO — Experiência do Portal do Investidor & Novo Login
status: final
updated: 2026-12-04
sources:
  - ./DESIGN.md
---

# EXPERIENCE.md — Portal do Investidor & Novo Login (SIGO)

## 1. Foundation

- **Superfícies cobertas:** Web Desktop (`>= 900px`), Tablet e Mobile (`360px–899px`).
- **Referência Visual:** `{DESIGN.md}` (`InvestidorThemeExtension`, modos `Obsidian Private` escuro por padrão e `Aurora Glass` claro via alternador).
- **Fronteira de Sistema:** o ambiente administrativo da construtora (`AdminInvestidoresScreen` em `/construtoras/:id/investidores`) permanece integralmente no tema operacional `SigoTheme` + `SigoLayout`.

## 2. Information Architecture

- **Acesso & Onboarding:**
  - `/login` (unificado modernizado, com alternador visual **Sou Investidor** | **Equipe / Construtora**) e alias `/investidor/login` (abre diretamente em modo Investidor).
  - `/investidor/cadastro` (cadastro público em 2 blocos lógicos: vínculo/identificação e credenciais).
  - `/investidor/aguardando-aprovacao` (acompanhamento transparente de aprovação ou estado bloqueado).
- **Portal Autenticado do Investidor (3 destinos principais no `InvestidorPortalShell` + drill-down de obra):**
  1. **Início (`/investidor/dashboard`):** resumo patrimonial consolidado + lista de aportes com contagem regressiva.
  2. **Documentos (`/investidor/documentos`):** verificação KYC (CNH, CPF, Certidão de Casamento) + cofre de contratos PDF.
  3. **Perfil (`/investidor/perfil`):** dados pessoais, dados bancários / chave PIX e alteração de senha.
  4. **Detalhe do Lote (`/investidor/lote/:loteId`):** progresso físico, etapas da obra e timeline de marcos.

## 3. Voice and Tone

- Clareza fiduciária, objetiva e transparente em português brasileiro (`pt-br`), comunicando prazos, rentabilidade e pendências sem jargão interno de canteiro ou back-office.

## 4. Component Patterns

- **Alternador de Perfil no Login:** no modo *Sou Investidor*, a vitrine destaca retorno, marcos auditados e CTA secundário *"Sou investidor? Criar conta"*; no modo *Equipe / Construtora*, adapta a narrativa para gestão de obras e aprovações.
- **Alternador de Tema (`InvestidorThemeToggleButton`):** acessível no Login, Cadastro, Aguardando, Detalhe do Lote e no Header do `InvestidorPortalShell` (`Obsidian` ↔ `Aurora`).
- **Remoção de Controles Mortos:** botões sociais inativos (Google/Apple) removidos da tela de login.

## 5. State Patterns

- **Loading:** indicadores temáticos no tom do acento ativo, preservando placeholders semânticos (`Key('resumo-loading-placeholder')`).
- **Empty:** mensagens orientativas em Dashboard sem aportes, Timeline sem marcos publicados e Cofre sem contratos.
- **Error:** banners recuperáveis com ação *"Tentar novamente"* preservando feedback em `SnackBar` de alta visibilidade.

## 6. Interaction Primitives

- Navegação responsiva: tabs horizontais no header para `>= 900px` e `NavigationBar` inferior para `< 900px`.
- Campos com foco explícito, toggle de visibilidade de senha no Login/Cadastro/Perfil e validação inline imediata.

## 7. Accessibility Floor

- Contraste mínimo WCAG AA em ambos os modos (`#CBD5E1` sobre superfícies escuras Obsidian; `#475569` / `#0A2540` sobre superfícies claras Aurora).
- Semântica combinada (cor + ícone + texto) em todos os badges de prazo, etapas de obra e status KYC.
- Alvos táteis mínimos de `48x48dp` e layout sem overflow em `360px`.

## 8. Key Flows

1. **Primeiro Acesso do Investidor:** abre `/login` (ou `/investidor/login`) em *Obsidian Private* → visualiza a vitrine patrimonial → cria conta em `/investidor/cadastro` ou autentica → se pendente, acompanha o stepper em `/investidor/aguardando-aprovacao` → ao ser aprovado, entra no Dashboard patrimonial.
2. **Auditoria de Obra e Documentos:** no Dashboard, avalia o próximo vencimento e clica em *"Acompanhar obra"* → inspeciona % físico, etapas e marcos → acessa *Documentos* para acompanhar aprovação KYC ou baixar contratos.
