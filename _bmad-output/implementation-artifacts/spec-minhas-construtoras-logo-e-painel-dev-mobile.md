---
title: 'Ajuste de logo sem sobreposição e botão Painel Dev compacto no mobile'
type: 'bugfix'
created: '2026-12-10'
status: 'done'
route: 'oneshot'
review_loop_iteration: 0
context: []
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** Na tela "Minhas Construtoras" (`ConstrutorasListScreen`), o nome da empresa e o gradiente escuro são renderizados sobrepostos à imagem da logo da construtora quando `logoUrl` está presente, prejudicando a leitura visual da marca. Além disso, em dispositivos menores (largura `<= 600px`), o botão "Painel Dev" na barra superior ocupa espaço horizontal excessivo com rótulo de texto.

**Approach:** Quando a construtora possuir uma `logoUrl` válida (não nula e não vazia), renderizar apenas a logo preenchendo o card (com `Tooltip` e `Semantics` para acessibilidade e fallback com o nome e ícone caso o carregamento falhe ou `logoUrl` seja nula/vazia). Na barra superior de `ConstrutorasListScreen`, quando a largura da tela for `<= 600px`, exibir o botão "Painel Dev" apenas com o ícone de chave (`Icons.build`) em formato `IconButton` compacto (`36x36`), mantendo o `FilledButton.icon` completo em telas maiores.

</frozen-after-approval>

## Implementation Notes

- Alterado `app/lib/src/features/construtoras/presentation/construtoras_list_screen.dart`:
  - Em `build`, adicionado `isCompact = MediaQuery.sizeOf(context).width <= 600` para renderizar `IconButton` compacto (`Key('dev-panel-button')`, `fixedSize: Size(36, 36)`, `tapTargetSize: MaterialTapTargetSize.padded`, ícone `Icons.build` tamanho `18`, `tooltip: 'Painel Dev'`) no mobile e `FilledButton.icon` completo em telas `> 600px`, com espaçamento `SizedBox(width: 6)` antes dos demais ícones da barra.
  - Nos cards de `GridView.builder`, validado `logoUrl` via `Uri.tryParse` (esquemas `http`/`https` e `host` não vazio); quando válida, renderiza `Image.network` sem gradiente nem `Text` sobreposto, com `Tooltip(excludeFromSemantics: true)` + `Semantics(label: construtora.name, excludeSemantics: true)` e `frameBuilder`/`errorBuilder` exibindo `_buildFallbackCardContent` durante o carregamento ou em caso de falha/ausência da logo.
- Atualizado `app/test/features/construtoras/construtoras_list_screen_test.dart` com mock HTTP local (`_FakeImageHttpOverrides`) e `Completer` para validar logo carregada sem sobreposição, estado de carregamento (`frameBuilder`), URL vazia/esquema inválido, falha HTTP 404 (`errorBuilder`), botão compacto no mobile (`390x844` e `320x640`), botão completo no desktop (`1024x768`), limite de breakpoint (`600px` vs `601px`) e usuário não-dev.
- Verificações finais executadas após os patches:
  - `flutter analyze lib/src/features/construtoras/presentation/construtoras_list_screen.dart test/features/construtoras/construtoras_list_screen_test.dart` → `No issues found!`.
  - `flutter test test/features/construtoras/construtoras_list_screen_test.dart` → `13/13` testes passaram (`All tests passed!`).

## Review Triage Log

- `[defer | medium preexistente]` `childAspectRatio: 3 / 2` com `BoxFit.cover` vs crop 1:1 em `dev_construtoras_list_screen.dart:318` — desalinhamento preexistente não causado por este diff; registrado em `_bmad-output/implementation-artifacts/deferred-work.md`.
- `[patch | medium]` `Image.network` sem placeholder durante o carregamento deixava o card em branco — corrigido usando `frameBuilder` exibindo `_buildFallbackCardContent` enquanto `!wasSynchronouslyLoaded && frame == null`.
- `[false]` Suposta ausência de backdrop para PNG transparente no tema escuro — refutado em `dev_construtoras_list_screen.dart:342-347`, pois o upload do Painel Dev grava logos como JPEG (`contentType: 'image/jpeg'`, sem canal alfa).
- `[defer | low preexistente]` `InkWell` sob imagem opaca cobrindo ripple — estrutura preexistente em `Card > InkWell > Stack`; registrado em `_bmad-output/implementation-artifacts/deferred-work.md`.
- `[patch | medium]` Aninhamento semântico redundante entre `InkWell`, `Tooltip` e `Semantics(button: true)` e duplicação de anúncio no fallback — corrigido com `Tooltip(excludeFromSemantics: true)` e `Semantics(label: construtora.name, excludeSemantics: true)` delegando `button` ao `InkWell` ancestral.
- `[patch | low]` Validação de `logoUrl` aceitava strings não-HTTP(S) — corrigido validando `Uri.tryParse` com esquema `http`/`https` e `host.isNotEmpty`.
- `[patch | low]` `BoxConstraints.tightFor(width: 36, height: 36)` reduzia a área de toque abaixo de `48x48` — substituído por `fixedSize: Size(36, 36)` com `tapTargetSize: MaterialTapTargetSize.padded`.
- `[false]` Faixa `601px–800px` e overflow em `320px` — `<= 600px` segue o breakpoint `isNarrow` do app (`sigo_top_bar.dart:120`) e atende explicitamente smartphones; verificado em teste que `320px` não gera overflow (`AppBar` elipsa o título).
- `[patch | low]` `addTearDown` após o loop `for` no teste de usuário não-dev — movido para antes do loop `for`.
- `[patch | medium]` Gaps nos testes (breakpoint `600` vs `601`, `320px` sem overflow, `logoUrl` com espaços e esquema inválido, estado de carregamento, semântica e reset de `_FakeImageHttpOverrides`) — adicionados os testes e corrigido o `addTearDown`.
- `[false]` Spec em `in-progress` e `Implementation Notes` vazio durante a revisão — esperado na sequência de `step-oneshot.md`, que finaliza a spec após a triagem da revisão.
