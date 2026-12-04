import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design_system/sigo_theme.dart';

/// Tokens visuais exclusivos do Portal do Investidor e da tela de Login.
///
/// Desacopla a experiência patrimonial do investidor do tema operacional ERP
/// (`SigoTheme`), suportando os presets Obsidian Private (escuro) e Aurora Glass (claro).
class InvestidorThemeExtension extends ThemeExtension<InvestidorThemeExtension> {
  final bool isDark;
  final Color surfaceBase;
  final Color surfaceRaised;
  final Color surfaceElevated;
  final Color borderHairline;
  final Color borderAccent;
  final Color heroStart;
  final Color heroEnd;
  final Color heroGlowPrimary;
  final Color heroGlowSecondary;
  final Color heroInk;
  final Color heroMuted;
  final Color inkPrimary;
  final Color inkSecondary;
  final Color inkMuted;
  final Color accentPrimary;
  final Color accentSecondary;
  final Color onAccent;
  final Color positiveBg;
  final Color positiveInk;
  final Color warningBg;
  final Color warningInk;
  final Color dangerBg;
  final Color dangerInk;
  final Color infoBg;
  final Color infoInk;
  final double cardRadius;

  const InvestidorThemeExtension({
    required this.isDark,
    required this.surfaceBase,
    required this.surfaceRaised,
    required this.surfaceElevated,
    required this.borderHairline,
    required this.borderAccent,
    required this.heroStart,
    required this.heroEnd,
    required this.heroGlowPrimary,
    required this.heroGlowSecondary,
    required this.heroInk,
    required this.heroMuted,
    required this.inkPrimary,
    required this.inkSecondary,
    required this.inkMuted,
    required this.accentPrimary,
    required this.accentSecondary,
    required this.onAccent,
    required this.positiveBg,
    required this.positiveInk,
    required this.warningBg,
    required this.warningInk,
    required this.dangerBg,
    required this.dangerInk,
    required this.infoBg,
    required this.infoInk,
    required this.cardRadius,
  });

  static const InvestidorThemeExtension obsidianDark = InvestidorThemeExtension(
    isDark: true,
    surfaceBase: Color(0xFF090D16),
    surfaceRaised: Color(0xFF111827),
    surfaceElevated: Color(0xFF161F30),
    borderHairline: Color(0xFF1F2937),
    borderAccent: Color(0x61D4AF37),
    heroStart: Color(0xFF0D1322),
    heroEnd: Color(0xFF070A12),
    heroGlowPrimary: Color(0x38D4AF37),
    heroGlowSecondary: Color(0x1F34D399),
    heroInk: Color(0xFFF8FAFC),
    heroMuted: Color(0xFFCBD5E1),
    inkPrimary: Color(0xFFF8FAFC),
    inkSecondary: Color(0xFFCBD5E1),
    inkMuted: Color(0xFF94A3B8),
    accentPrimary: Color(0xFFD4AF37),
    accentSecondary: Color(0xFFE5C158),
    onAccent: Color(0xFF090D16),
    positiveBg: Color(0x1F34D399),
    positiveInk: Color(0xFF34D399),
    warningBg: Color(0x24FBBF24),
    warningInk: Color(0xFFFBBF24),
    dangerBg: Color(0x24F87171),
    dangerInk: Color(0xFFF87171),
    infoBg: Color(0x2460A5FA),
    infoInk: Color(0xFF60A5FA),
    cardRadius: 16,
  );

  static const InvestidorThemeExtension auroraLight = InvestidorThemeExtension(
    isDark: false,
    surfaceBase: Color(0xFFF4F7FB),
    surfaceRaised: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFEBF1F8),
    borderHairline: Color(0xFFDCE5F0),
    borderAccent: Color(0x590EA5E9),
    heroStart: Color(0xFF0A2540),
    heroEnd: Color(0xFF0E355A),
    heroGlowPrimary: Color(0x590EA5E9),
    heroGlowSecondary: Color(0x4700B894),
    heroInk: Color(0xFFFFFFFF),
    heroMuted: Color(0xFFCBD5E1),
    inkPrimary: Color(0xFF0A2540),
    inkSecondary: Color(0xFF475569),
    inkMuted: Color(0xFF64748B),
    accentPrimary: Color(0xFF0284C7),
    accentSecondary: Color(0xFF00B894),
    onAccent: Color(0xFFFFFFFF),
    positiveBg: Color(0xFFD1FAE5),
    positiveInk: Color(0xFF059669),
    warningBg: Color(0xFFFFF7ED),
    warningInk: Color(0xFF9A3412),
    dangerBg: Color(0xFFFEF2F2),
    dangerInk: Color(0xFF991B1B),
    infoBg: Color(0xFFE0F2FE),
    infoInk: Color(0xFF0284C7),
    cardRadius: 20,
  );

  @override
  InvestidorThemeExtension copyWith({
    bool? isDark,
    Color? surfaceBase,
    Color? surfaceRaised,
    Color? surfaceElevated,
    Color? borderHairline,
    Color? borderAccent,
    Color? heroStart,
    Color? heroEnd,
    Color? heroGlowPrimary,
    Color? heroGlowSecondary,
    Color? heroInk,
    Color? heroMuted,
    Color? inkPrimary,
    Color? inkSecondary,
    Color? inkMuted,
    Color? accentPrimary,
    Color? accentSecondary,
    Color? onAccent,
    Color? positiveBg,
    Color? positiveInk,
    Color? warningBg,
    Color? warningInk,
    Color? dangerBg,
    Color? dangerInk,
    Color? infoBg,
    Color? infoInk,
    double? cardRadius,
  }) {
    return InvestidorThemeExtension(
      isDark: isDark ?? this.isDark,
      surfaceBase: surfaceBase ?? this.surfaceBase,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      borderHairline: borderHairline ?? this.borderHairline,
      borderAccent: borderAccent ?? this.borderAccent,
      heroStart: heroStart ?? this.heroStart,
      heroEnd: heroEnd ?? this.heroEnd,
      heroGlowPrimary: heroGlowPrimary ?? this.heroGlowPrimary,
      heroGlowSecondary: heroGlowSecondary ?? this.heroGlowSecondary,
      heroInk: heroInk ?? this.heroInk,
      heroMuted: heroMuted ?? this.heroMuted,
      inkPrimary: inkPrimary ?? this.inkPrimary,
      inkSecondary: inkSecondary ?? this.inkSecondary,
      inkMuted: inkMuted ?? this.inkMuted,
      accentPrimary: accentPrimary ?? this.accentPrimary,
      accentSecondary: accentSecondary ?? this.accentSecondary,
      onAccent: onAccent ?? this.onAccent,
      positiveBg: positiveBg ?? this.positiveBg,
      positiveInk: positiveInk ?? this.positiveInk,
      warningBg: warningBg ?? this.warningBg,
      warningInk: warningInk ?? this.warningInk,
      dangerBg: dangerBg ?? this.dangerBg,
      dangerInk: dangerInk ?? this.dangerInk,
      infoBg: infoBg ?? this.infoBg,
      infoInk: infoInk ?? this.infoInk,
      cardRadius: cardRadius ?? this.cardRadius,
    );
  }

  @override
  InvestidorThemeExtension lerp(
    ThemeExtension<InvestidorThemeExtension>? other,
    double t,
  ) {
    if (other is! InvestidorThemeExtension) {
      return this;
    }
    return InvestidorThemeExtension(
      isDark: t < 0.5 ? isDark : other.isDark,
      surfaceBase: Color.lerp(surfaceBase, other.surfaceBase, t)!,
      surfaceRaised: Color.lerp(surfaceRaised, other.surfaceRaised, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      borderHairline: Color.lerp(borderHairline, other.borderHairline, t)!,
      borderAccent: Color.lerp(borderAccent, other.borderAccent, t)!,
      heroStart: Color.lerp(heroStart, other.heroStart, t)!,
      heroEnd: Color.lerp(heroEnd, other.heroEnd, t)!,
      heroGlowPrimary: Color.lerp(heroGlowPrimary, other.heroGlowPrimary, t)!,
      heroGlowSecondary: Color.lerp(
        heroGlowSecondary,
        other.heroGlowSecondary,
        t,
      )!,
      heroInk: Color.lerp(heroInk, other.heroInk, t)!,
      heroMuted: Color.lerp(heroMuted, other.heroMuted, t)!,
      inkPrimary: Color.lerp(inkPrimary, other.inkPrimary, t)!,
      inkSecondary: Color.lerp(inkSecondary, other.inkSecondary, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      accentPrimary: Color.lerp(accentPrimary, other.accentPrimary, t)!,
      accentSecondary: Color.lerp(accentSecondary, other.accentSecondary, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      positiveBg: Color.lerp(positiveBg, other.positiveBg, t)!,
      positiveInk: Color.lerp(positiveInk, other.positiveInk, t)!,
      warningBg: Color.lerp(warningBg, other.warningBg, t)!,
      warningInk: Color.lerp(warningInk, other.warningInk, t)!,
      dangerBg: Color.lerp(dangerBg, other.dangerBg, t)!,
      dangerInk: Color.lerp(dangerInk, other.dangerInk, t)!,
      infoBg: Color.lerp(infoBg, other.infoBg, t)!,
      infoInk: Color.lerp(infoInk, other.infoInk, t)!,
      cardRadius: lerpDouble(cardRadius, other.cardRadius, t) ?? cardRadius,
    );
  }
}

/// Construtor de `ThemeData` para Obsidian Private (dark) e Aurora Glass (light).
abstract final class InvestidorTheme {
  static ThemeData get darkTheme =>
      _buildTheme(InvestidorThemeExtension.obsidianDark);

  static ThemeData get lightTheme =>
      _buildTheme(InvestidorThemeExtension.auroraLight);

  static ThemeData _buildTheme(InvestidorThemeExtension ext) {
    final brightness = ext.isDark ? Brightness.dark : Brightness.light;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: ext.accentPrimary,
      onPrimary: ext.onAccent,
      primaryContainer: ext.infoBg,
      onPrimaryContainer: ext.infoInk,
      secondary: ext.accentSecondary,
      onSecondary: ext.onAccent,
      error: ext.dangerInk,
      onError: ext.isDark ? const Color(0xFF090D16) : Colors.white,
      errorContainer: ext.dangerBg,
      onErrorContainer: ext.dangerInk,
      surface: ext.surfaceRaised,
      onSurface: ext.inkPrimary,
      onSurfaceVariant: ext.inkSecondary,
      outline: ext.borderHairline,
      surfaceContainerLowest: ext.surfaceBase,
      surfaceContainerLow: ext.surfaceRaised,
      surfaceContainer: ext.surfaceElevated,
      surfaceContainerHigh: ext.surfaceElevated,
    );

    final textTheme = const TextTheme(
      displayLarge: TextStyle(
        fontSize: 36,
        height: 1.15,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
      ),
      displayMedium: TextStyle(
        fontSize: 28,
        height: 1.22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
      displaySmall: TextStyle(
        fontSize: 24,
        height: 1.28,
        fontWeight: FontWeight.w700,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        height: 1.35,
        fontWeight: FontWeight.w700,
      ),
      titleMedium: TextStyle(
        fontSize: 17,
        height: 1.35,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: TextStyle(
        fontSize: 15,
        height: 1.48,
        fontWeight: FontWeight.w400,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        height: 1.45,
        fontWeight: FontWeight.w400,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        height: 1.4,
        fontWeight: FontWeight.w400,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        height: 1.3,
        fontWeight: FontWeight.w600,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        height: 1.25,
        fontWeight: FontWeight.w600,
      ),
    ).apply(
      bodyColor: ext.inkPrimary,
      displayColor: ext.inkPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: ext.surfaceBase,
      canvasColor: ext.surfaceElevated,
      dividerColor: ext.borderHairline,
      textTheme: textTheme,
      extensions: <ThemeExtension<dynamic>>[
        ext,
        SigoTheme.extension,
      ],
      appBarTheme: AppBarTheme(
        backgroundColor: ext.isDark ? ext.surfaceBase : ext.heroStart,
        foregroundColor: ext.isDark ? ext.inkPrimary : ext.heroInk,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: ext.accentPrimary,
          foregroundColor: ext.onAccent,
          disabledBackgroundColor: ext.borderHairline,
          disabledForegroundColor: ext.inkMuted,
          elevation: 0,
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: ext.accentPrimary,
          foregroundColor: ext.onAccent,
          disabledBackgroundColor: ext.borderHairline,
          disabledForegroundColor: ext.inkMuted,
          minimumSize: const Size(48, 46),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ext.inkPrimary,
          side: BorderSide(color: ext.borderHairline),
          minimumSize: const Size(48, 46),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: ext.accentPrimary,
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ext.isDark ? ext.surfaceElevated : ext.surfaceRaised,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderSide: BorderSide(color: ext.borderHairline),
          borderRadius: BorderRadius.circular(12),
        ),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: ext.borderHairline),
          borderRadius: BorderRadius.circular(12),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: ext.accentPrimary, width: 1.8),
          borderRadius: BorderRadius.circular(12),
        ),
        errorBorder: OutlineInputBorder(
          borderSide: BorderSide(color: ext.dangerInk),
          borderRadius: BorderRadius.circular(12),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderSide: BorderSide(color: ext.dangerInk, width: 1.8),
          borderRadius: BorderRadius.circular(12),
        ),
        labelStyle: TextStyle(color: ext.inkSecondary),
        hintStyle: TextStyle(color: ext.inkMuted),
        prefixIconColor: ext.inkMuted,
        suffixIconColor: ext.inkMuted,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: ext.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        indicatorColor: ext.accentPrimary.withValues(
          alpha: ext.isDark ? 0.18 : 0.14,
        ),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? ext.accentPrimary : ext.inkMuted,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? ext.accentPrimary : ext.inkMuted,
          );
        }),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: ext.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ext.cardRadius),
          side: BorderSide(color: ext.borderHairline),
        ),
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: ext.inkPrimary,
        ),
        contentTextStyle: TextStyle(
          fontSize: 14,
          color: ext.inkSecondary,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: ext.isDark ? ext.surfaceElevated : ext.heroStart,
        contentTextStyle: TextStyle(color: ext.heroInk, fontSize: 14),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: ext.borderHairline,
        thickness: 1,
      ),
    );
  }
}

/// Estado global de tema exclusivo para Login e Portal do Investidor.
/// Inicia em `ThemeMode.dark` (Obsidian Private) para máximo impacto inicial.
final investidorThemeModeProvider =
    NotifierProvider<InvestidorThemeModeNotifier, ThemeMode>(
      InvestidorThemeModeNotifier.new,
    );

class InvestidorThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.dark;

  void toggle() {
    state = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
  }

  void setMode(ThemeMode mode) {
    state = mode;
  }
}

/// Aplica `InvestidorTheme.darkTheme` ou `InvestidorTheme.lightTheme` a toda a
/// subárvore sem interferir no `SigoTheme` do ERP operacional.
class InvestidorThemeScope extends ConsumerWidget {
  final Widget child;

  const InvestidorThemeScope({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(investidorThemeModeProvider);
    final themeData = mode == ThemeMode.dark
        ? InvestidorTheme.darkTheme
        : InvestidorTheme.lightTheme;

    return Theme(data: themeData, child: child);
  }
}

/// Alternador visual entre Obsidian Private (escuro) e Aurora Glass (claro).
class InvestidorThemeToggleButton extends ConsumerWidget {
  final bool onDarkHero;
  final bool compact;

  const InvestidorThemeToggleButton({
    super.key,
    this.onDarkHero = false,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inv = context.investidorTheme;
    final mode = ref.watch(investidorThemeModeProvider);
    final isDark = mode == ThemeMode.dark;

    final fg = onDarkHero ? inv.heroInk : inv.inkPrimary;
    final bg = onDarkHero
        ? Colors.white.withValues(alpha: 0.12)
        : inv.surfaceElevated;
    final borderColor = onDarkHero
        ? Colors.white.withValues(alpha: 0.20)
        : inv.borderHairline;
    final iconColor = isDark
        ? inv.accentPrimary
        : (onDarkHero ? const Color(0xFF7DD3FC) : inv.accentPrimary);

    final tooltip = isDark
        ? 'Modo claro (Aurora)'
        : 'Modo escuro (Obsidian)';

    if (compact) {
      return IconButton(
        key: const Key('investidor-theme-toggle'),
        tooltip: tooltip,
        onPressed: () => ref.read(investidorThemeModeProvider.notifier).toggle(),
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
        key: const Key('investidor-theme-toggle'),
        borderRadius: BorderRadius.circular(999),
        onTap: () => ref.read(investidorThemeModeProvider.notifier).toggle(),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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

/// Facilita leitura do `InvestidorThemeExtension` no contexto com fallback seguro
/// para testes de widget isolados fora de `InvestidorThemeScope`.
extension InvestidorThemeContext on BuildContext {
  InvestidorThemeExtension get investidorTheme =>
      Theme.of(this).extension<InvestidorThemeExtension>() ??
      InvestidorThemeExtension.auroraLight;
}
