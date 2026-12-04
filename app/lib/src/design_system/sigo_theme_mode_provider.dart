import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'sigo_theme.dart';

/// Estado global de tema do SIGO (Obsidian Private escuro e Aurora Glass claro).
/// Inicia em `ThemeMode.dark` para unificar ERP operacional, Login e Portal do Investidor.
class SigoThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.dark;

  void toggle() {
    state = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
  }

  void setMode(ThemeMode mode) {
    state = mode;
  }
}

final sigoThemeModeProvider = NotifierProvider<SigoThemeModeNotifier, ThemeMode>(
  SigoThemeModeNotifier.new,
);

/// Alternador visual reutilizável entre Obsidian Private (escuro) e Aurora Glass (claro).
class SigoThemeToggleButton extends ConsumerWidget {
  final bool onDarkHeader;
  final bool compact;

  const SigoThemeToggleButton({
    super.key,
    this.onDarkHeader = true,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sigo = context.sigoTheme;
    final mode = ref.watch(sigoThemeModeProvider);
    final isDark = mode == ThemeMode.dark;

    final fg = onDarkHeader ? sigo.focusHeader : sigo.inkPrimary;
    final bg = onDarkHeader
        ? sigo.focusHeader.withValues(alpha: 0.12)
        : sigo.surfaceElevated;
    final borderColor = onDarkHeader
        ? sigo.focusHeader.withValues(alpha: 0.22)
        : sigo.borderHairline;
    final iconColor = onDarkHeader ? sigo.focusSidebar : sigo.actionBlue;

    final tooltip = isDark
        ? 'Modo claro (Aurora)'
        : 'Modo escuro (Obsidian)';

    if (compact) {
      return IconButton(
        key: const Key('sigo-theme-toggle'),
        tooltip: tooltip,
        onPressed: () => ref.read(sigoThemeModeProvider.notifier).toggle(),
        constraints: const BoxConstraints.tightFor(width: 36, height: 36),
        padding: EdgeInsets.zero,
        style: IconButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          side: BorderSide(color: borderColor),
        ),
        icon: Icon(
          isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
          size: 18,
          color: iconColor,
        ),
      );
    }

    return Tooltip(
      message: tooltip,
      child: InkWell(
        key: const Key('sigo-theme-toggle'),
        borderRadius: BorderRadius.circular(999),
        onTap: () => ref.read(sigoThemeModeProvider.notifier).toggle(),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                size: 16,
                color: iconColor,
              ),
              const SizedBox(width: 6),
              Text(
                isDark ? 'Aurora' : 'Obsidian',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
