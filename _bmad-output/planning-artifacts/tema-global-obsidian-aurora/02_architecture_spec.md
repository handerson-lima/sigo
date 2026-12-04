# 02 — Especificação Técnica e Arquitetural

## 1. Unificação do Estado de Tema (`ThemeMode` Global)

Atualmente o Portal do Investidor controla seu tema via `investidorThemeModeProvider` (`app/lib/src/features/investidor/presentation/theme/investidor_theme.dart`), enquanto `app/lib/main.dart` instancia apenas `theme: SigoTheme.lightTheme`.

### Arquitetura Alvo

1. **Provider global único:**
   - Criar `app/lib/src/design_system/sigo_theme_mode_provider.dart` com `sigoThemeModeProvider` (`NotifierProvider<SigoThemeModeNotifier, ThemeMode>`), iniciando em `ThemeMode.dark` (ou configurável via parâmetro/persistência futura).
   - Em `investidor_theme.dart`, fazer `investidorThemeModeProvider` ler/delegar ao `sigoThemeModeProvider` (ou apontar diretamente para ele via alias/proxy), garantindo que alternar o tema no **Login**, no **Portal do Investidor** ou na **`SigoTopBar` do ERP** mantenha todo o app sincronizado em tempo real.
2. **Wiring no `MaterialApp.router` (`app/lib/main.dart`):**
   ```dart
   final themeMode = ref.watch(sigoThemeModeProvider);

   return MaterialApp.router(
     title: 'SIGO',
     theme: SigoTheme.lightTheme,
     darkTheme: SigoTheme.darkTheme,
     themeMode: themeMode,
     routerConfig: goRouter,
   );
   ```
3. **Widget reutilizável `SigoThemeToggleButton`:**
   - Criar em `app/lib/src/common_widgets/` (ou em `app/lib/src/design_system/`) um botão de alternância consistente (`Key('sigo-theme-toggle')`) para uso na `SigoTopBar`, reutilizando a mesma UX visual (`Aurora` ↔ `Obsidian`).

---

## 2. Separação de Layout: ERP Operacional vs. Portal do Investidor

| Superfície | Tema Aplicado | Estrutura de Navegação (Layout) |
|---|---|---|
| **Login (`/login`, `/investidor/login`)** | Obsidian / Aurora (`InvestidorThemeScope`) | Split-screen assimétrico 7/5 (desktop) e hero compacto + sheet (mobile), com alternador de perfil e tema |
| **Portal do Investidor (`/investidor/*`)** | Obsidian / Aurora (`InvestidorThemeScope`) | `InvestidorPortalShell` sem sidebar ERP: Top Header horizontal com abas em pílula (desktop `>= 900px`) e `NavigationBar` inferior (mobile `< 900px`) |
| **ERP Operacional (`/`, `/construtoras/*`, `/dev`)** | Obsidian / Aurora (`SigoTheme.darkTheme` / `SigoTheme.lightTheme`) | `SigoLayout` mantendo `SigoSidebar` colapsável + `SigoTopBar` reestilizados para Obsidian/Aurora, com `SigoThemeToggleButton` na topbar |

### Justificativa de Arquitetura
- O ERP operacional possui mais de 12 módulos contextuais por construtora/obra (`Dashboard`, `Loteamentos`, `Diário`, `Chamada Diária`, `EPIs`, `ADM`, `Compras`, `Visão 360`, `Funcionários`, `Equipes`, `Fornecedores`, `Almoxarifado`, `Financeiro`, `Investidores`, `Membros`). Manter a `SigoSidebar` colapsável evita poluição no cabeçalho superior, enquanto a adoção integral da paleta Obsidian/Aurora unifica a estética e a qualidade visual de todo o produto.

---

## 3. Diretrizes de Implementação para Componentes Globais

1. **`SigoTheme.lightTheme` e `SigoTheme.darkTheme` (`sigo_theme.dart`):**
   - Configurar `ColorScheme` com `brightness` explícita (`Brightness.light` / `Brightness.dark`).
   - Configurar `cardTheme`, `dialogTheme` (`DialogThemeData`), `bottomSheetTheme`, `popupMenuTheme`, `snackBarTheme`, `dataTableTheme`, `chipTheme`, `dividerTheme`, `floatingActionButtonTheme` e `inputDecorationTheme` para que componentes padrão do Material 3 já herdem o visual Obsidian/Aurora automaticamente sem precisar estilizar cada tela manualmente.
   - Registrar `SigoTheme.lightExtension` em `lightTheme` e `SigoTheme.darkExtension` em `darkTheme` (mantendo `static const SigoThemeExtension extension = lightExtension;` para total compatibilidade com os testes).
2. **`SigoTopBar` (`sigo_top_bar.dart`):**
   - Fundo com gradiente `sigo.headerStart → sigo.headerEnd` e borda inferior sutil no Obsidian (`sigo.borderHairline`).
   - `LoteamentoSwitcher`: substituir `Colors.white` / `Colors.black87` / `Colors.amber` por `sigo.surfaceRaised` (ou `surfaceElevated` no dark), `sigo.borderHairline`, `sigo.inkPrimary` e `sigo.brandGold`.
   - `_ChangePasswordDialog`: substituir `Colors.orange` / `Colors.white` / `Colors.red.shade700` por tokens de `SigoThemeExtension` / `ColorScheme`.
3. **`SigoSidebar` (`sigo_sidebar.dart`):**
   - Fundo `sigo.sidebar` (`#070A12` no Obsidian, `#0A2540` no Aurora) com borda direita `1px` `sigo.borderHairline` no modo escuro.
   - Item ativo com pill translúcido usando `sigo.focusSidebar` (dourado `#D4AF37` no Obsidian, ciano `#38BDF8` no Aurora).

---

## 4. Contrato de Retrocompatibilidade de Testes

1. **Testes que instanciam `MaterialApp(theme: SigoTheme.lightTheme, ...)`:**
   - Continuarão funcionando sem alteração porque `SigoTheme.lightTheme` continua válido e `SigoTheme.extension` continua apontando para o preset claro com `#FFF7ED`, `#FEF2F2` e `#1E40AF`.
2. **Testes de `ProviderScope` com `MyApp()` (`auth_initialization_widget_test.dart`):**
   - Como `MyApp()` usará `sigoThemeModeProvider` (default `ThemeMode.dark`), `LoginScreen` já usa `InvestidorThemeScope` com `ThemeMode.dark` como padrão e todos os asserts (`2 TextFormField`, `1 'SIGO'`, `1 'Sistema Inteligente de Gestão de Obras'`, `1 Image`) continuam válidos.
3. **Testes de `SigoTopBar` (`sigo_top_bar_test.dart`):**
   - O `SigoThemeToggleButton` na `SigoTopBar` deve degradar graciosamente mesmo quando `SigoTopBar` for renderizada em testes sem `ProviderScope`? Atenção: `SigoTopBar` já é um `ConsumerWidget` e todos os testes de `SigoTopBar` já envolvem o widget em `ProviderScope`. Mesmo assim, garantir que o botão não cause overflow em larguras estreitas (`<= 600px` usando modo compacto `IconButton` em `< 900px`).
4. **Testes de `SigoSidebar` (`sigo_sidebar_test.dart`) e `SigoBreadcrumbs` (`sigo_breadcrumbs_test.dart`):**
   - Manter os textos exatos dos itens de menu e das rotas, alterando apenas propriedades visuais.
