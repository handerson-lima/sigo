import 'package:flutter/material.dart';

class SigoThemeExtension extends ThemeExtension<SigoThemeExtension> {
  final bool isDark;
  final Color surfaceBase;
  final Color surfaceRaised;
  final Color surfaceElevated;
  final Color inkPrimary;
  final Color inkSecondary;
  final Color inkDisabled;
  final Color brandBlue;
  final Color brandGold;
  final Color actionBlue;
  final Color onAccent;
  final Color sidebar;
  final Color sidebarInk;
  final Color sidebarMuted;
  final Color headerStart;
  final Color headerEnd;
  final Color actionHover;
  final Color actionPressed;
  final Color focusLight;
  final Color focusSidebar;
  final Color focusHeader;
  final Color borderControl;
  final Color borderHairline;
  final Color borderAccent;
  final Color danger;

  final Color lotOnTimeBg;
  final Color lotOnTimeInk;
  final Color lotDelayedBg;
  final Color lotDelayedInk;
  final Color lotPausedBg;
  final Color lotPausedInk;
  final Color lotCompleteBg;
  final Color lotCompleteInk;
  final Color infoBg;
  final Color infoInk;

  const SigoThemeExtension({
    required this.isDark,
    required this.surfaceBase,
    required this.surfaceRaised,
    required this.surfaceElevated,
    required this.inkPrimary,
    required this.inkSecondary,
    required this.inkDisabled,
    required this.brandBlue,
    required this.brandGold,
    required this.actionBlue,
    required this.onAccent,
    required this.sidebar,
    required this.sidebarInk,
    required this.sidebarMuted,
    required this.headerStart,
    required this.headerEnd,
    required this.actionHover,
    required this.actionPressed,
    required this.focusLight,
    required this.focusSidebar,
    required this.focusHeader,
    required this.borderControl,
    required this.borderHairline,
    required this.borderAccent,
    required this.danger,
    required this.lotOnTimeBg,
    required this.lotOnTimeInk,
    required this.lotDelayedBg,
    required this.lotDelayedInk,
    required this.lotPausedBg,
    required this.lotPausedInk,
    required this.lotCompleteBg,
    required this.lotCompleteInk,
    required this.infoBg,
    required this.infoInk,
  });

  @override
  SigoThemeExtension copyWith({
    bool? isDark,
    Color? surfaceBase,
    Color? surfaceRaised,
    Color? surfaceElevated,
    Color? inkPrimary,
    Color? inkSecondary,
    Color? inkDisabled,
    Color? brandBlue,
    Color? brandGold,
    Color? actionBlue,
    Color? onAccent,
    Color? sidebar,
    Color? sidebarInk,
    Color? sidebarMuted,
    Color? headerStart,
    Color? headerEnd,
    Color? actionHover,
    Color? actionPressed,
    Color? focusLight,
    Color? focusSidebar,
    Color? focusHeader,
    Color? borderControl,
    Color? borderHairline,
    Color? borderAccent,
    Color? danger,
    Color? lotOnTimeBg,
    Color? lotOnTimeInk,
    Color? lotDelayedBg,
    Color? lotDelayedInk,
    Color? lotPausedBg,
    Color? lotPausedInk,
    Color? lotCompleteBg,
    Color? lotCompleteInk,
    Color? infoBg,
    Color? infoInk,
  }) {
    return SigoThemeExtension(
      isDark: isDark ?? this.isDark,
      surfaceBase: surfaceBase ?? this.surfaceBase,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      inkPrimary: inkPrimary ?? this.inkPrimary,
      inkSecondary: inkSecondary ?? this.inkSecondary,
      inkDisabled: inkDisabled ?? this.inkDisabled,
      brandBlue: brandBlue ?? this.brandBlue,
      brandGold: brandGold ?? this.brandGold,
      actionBlue: actionBlue ?? this.actionBlue,
      onAccent: onAccent ?? this.onAccent,
      sidebar: sidebar ?? this.sidebar,
      sidebarInk: sidebarInk ?? this.sidebarInk,
      sidebarMuted: sidebarMuted ?? this.sidebarMuted,
      headerStart: headerStart ?? this.headerStart,
      headerEnd: headerEnd ?? this.headerEnd,
      actionHover: actionHover ?? this.actionHover,
      actionPressed: actionPressed ?? this.actionPressed,
      focusLight: focusLight ?? this.focusLight,
      focusSidebar: focusSidebar ?? this.focusSidebar,
      focusHeader: focusHeader ?? this.focusHeader,
      borderControl: borderControl ?? this.borderControl,
      borderHairline: borderHairline ?? this.borderHairline,
      borderAccent: borderAccent ?? this.borderAccent,
      danger: danger ?? this.danger,
      lotOnTimeBg: lotOnTimeBg ?? this.lotOnTimeBg,
      lotOnTimeInk: lotOnTimeInk ?? this.lotOnTimeInk,
      lotDelayedBg: lotDelayedBg ?? this.lotDelayedBg,
      lotDelayedInk: lotDelayedInk ?? this.lotDelayedInk,
      lotPausedBg: lotPausedBg ?? this.lotPausedBg,
      lotPausedInk: lotPausedInk ?? this.lotPausedInk,
      lotCompleteBg: lotCompleteBg ?? this.lotCompleteBg,
      lotCompleteInk: lotCompleteInk ?? this.lotCompleteInk,
      infoBg: infoBg ?? this.infoBg,
      infoInk: infoInk ?? this.infoInk,
    );
  }

  @override
  SigoThemeExtension lerp(ThemeExtension<SigoThemeExtension>? other, double t) {
    if (other is! SigoThemeExtension) {
      return this;
    }
    return SigoThemeExtension(
      isDark: t < 0.5 ? isDark : other.isDark,
      surfaceBase: Color.lerp(surfaceBase, other.surfaceBase, t)!,
      surfaceRaised: Color.lerp(surfaceRaised, other.surfaceRaised, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      inkPrimary: Color.lerp(inkPrimary, other.inkPrimary, t)!,
      inkSecondary: Color.lerp(inkSecondary, other.inkSecondary, t)!,
      inkDisabled: Color.lerp(inkDisabled, other.inkDisabled, t)!,
      brandBlue: Color.lerp(brandBlue, other.brandBlue, t)!,
      brandGold: Color.lerp(brandGold, other.brandGold, t)!,
      actionBlue: Color.lerp(actionBlue, other.actionBlue, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      sidebar: Color.lerp(sidebar, other.sidebar, t)!,
      sidebarInk: Color.lerp(sidebarInk, other.sidebarInk, t)!,
      sidebarMuted: Color.lerp(sidebarMuted, other.sidebarMuted, t)!,
      headerStart: Color.lerp(headerStart, other.headerStart, t)!,
      headerEnd: Color.lerp(headerEnd, other.headerEnd, t)!,
      actionHover: Color.lerp(actionHover, other.actionHover, t)!,
      actionPressed: Color.lerp(actionPressed, other.actionPressed, t)!,
      focusLight: Color.lerp(focusLight, other.focusLight, t)!,
      focusSidebar: Color.lerp(focusSidebar, other.focusSidebar, t)!,
      focusHeader: Color.lerp(focusHeader, other.focusHeader, t)!,
      borderControl: Color.lerp(borderControl, other.borderControl, t)!,
      borderHairline: Color.lerp(borderHairline, other.borderHairline, t)!,
      borderAccent: Color.lerp(borderAccent, other.borderAccent, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      lotOnTimeBg: Color.lerp(lotOnTimeBg, other.lotOnTimeBg, t)!,
      lotOnTimeInk: Color.lerp(lotOnTimeInk, other.lotOnTimeInk, t)!,
      lotDelayedBg: Color.lerp(lotDelayedBg, other.lotDelayedBg, t)!,
      lotDelayedInk: Color.lerp(lotDelayedInk, other.lotDelayedInk, t)!,
      lotPausedBg: Color.lerp(lotPausedBg, other.lotPausedBg, t)!,
      lotPausedInk: Color.lerp(lotPausedInk, other.lotPausedInk, t)!,
      lotCompleteBg: Color.lerp(lotCompleteBg, other.lotCompleteBg, t)!,
      lotCompleteInk: Color.lerp(lotCompleteInk, other.lotCompleteInk, t)!,
      infoBg: Color.lerp(infoBg, other.infoBg, t)!,
      infoInk: Color.lerp(infoInk, other.infoInk, t)!,
    );
  }
}

class SigoTheme {
  /// Preset claro Aurora Glass.
  static const SigoThemeExtension lightExtension = SigoThemeExtension(
    isDark: false,
    surfaceBase: Color(0xFFF4F7FB),
    surfaceRaised: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFEBF1F8),
    inkPrimary: Color(0xFF0A2540),
    inkSecondary: Color(0xFF475569),
    inkDisabled: Color(0xFF64748B),
    sidebar: Color(0xFF0A2540),
    sidebarInk: Color(0xFFFFFFFF),
    sidebarMuted: Color(0xFFCBD5E1),
    headerStart: Color(0xFF0A2540),
    headerEnd: Color(0xFF0E355A),
    actionBlue: Color(0xFF0284C7),
    actionHover: Color(0xFF0369A1),
    actionPressed: Color(0xFF075985),
    brandBlue: Color(0xFF0EA5E9),
    brandGold: Color(0xFF00B894),
    onAccent: Color(0xFFFFFFFF),
    focusLight: Color(0xFF0284C7),
    focusSidebar: Color(0xFF38BDF8),
    focusHeader: Color(0xFFFFFFFF),
    borderControl: Color(0xFF64748B),
    borderHairline: Color(0xFFDCE5F0),
    borderAccent: Color(0x590EA5E9),
    danger: Color(0xFFDC2626),
    lotOnTimeBg: Color(0xFFF0FDF4),
    lotOnTimeInk: Color(0xFF166534),
    lotDelayedBg: Color(0xFFFEF2F2),
    lotDelayedInk: Color(0xFF991B1B),
    lotPausedBg: Color(0xFFFFF7ED),
    lotPausedInk: Color(0xFF9A3412),
    lotCompleteBg: Color(0xFFE0F2FE),
    lotCompleteInk: Color(0xFF1E40AF),
    infoBg: Color(0xFFE0F2FE),
    infoInk: Color(0xFF0284C7),
  );

  /// Preset escuro Obsidian Private.
  static const SigoThemeExtension darkExtension = SigoThemeExtension(
    isDark: true,
    surfaceBase: Color(0xFF090D16),
    surfaceRaised: Color(0xFF111827),
    surfaceElevated: Color(0xFF161F30),
    inkPrimary: Color(0xFFF8FAFC),
    inkSecondary: Color(0xFFCBD5E1),
    inkDisabled: Color(0xFF94A3B8),
    sidebar: Color(0xFF070A12),
    sidebarInk: Color(0xFFF8FAFC),
    sidebarMuted: Color(0xFF94A3B8),
    headerStart: Color(0xFF0D1322),
    headerEnd: Color(0xFF070A12),
    actionBlue: Color(0xFFD4AF37),
    actionHover: Color(0xFFE5C158),
    actionPressed: Color(0xFFB59024),
    brandBlue: Color(0xFF60A5FA),
    brandGold: Color(0xFFE5C158),
    onAccent: Color(0xFF090D16),
    focusLight: Color(0xFFD4AF37),
    focusSidebar: Color(0xFFD4AF37),
    focusHeader: Color(0xFFF8FAFC),
    borderControl: Color(0xFF334155),
    borderHairline: Color(0xFF1F2937),
    borderAccent: Color(0x61D4AF37),
    danger: Color(0xFFF87171),
    lotOnTimeBg: Color(0x1F34D399),
    lotOnTimeInk: Color(0xFF34D399),
    lotDelayedBg: Color(0x24F87171),
    lotDelayedInk: Color(0xFFF87171),
    lotPausedBg: Color(0x24FBBF24),
    lotPausedInk: Color(0xFFFBBF24),
    lotCompleteBg: Color(0x2460A5FA),
    lotCompleteInk: Color(0xFF60A5FA),
    infoBg: Color(0x2460A5FA),
    infoInk: Color(0xFF60A5FA),
  );

  static const SigoThemeExtension extension = lightExtension;

  static ThemeData get lightTheme => _buildTheme(lightExtension);

  static ThemeData get darkTheme => _buildTheme(darkExtension);

  static ThemeData _buildTheme(SigoThemeExtension ext) {
    final brightness = ext.isDark ? Brightness.dark : Brightness.light;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: ext.actionBlue,
      onPrimary: ext.onAccent,
      primaryContainer: ext.infoBg,
      onPrimaryContainer: ext.infoInk,
      secondary: ext.brandGold,
      onSecondary: ext.onAccent,
      error: ext.danger,
      onError: ext.isDark ? ext.surfaceBase : ext.surfaceRaised,
      errorContainer: ext.lotDelayedBg,
      onErrorContainer: ext.lotDelayedInk,
      surface: ext.surfaceRaised,
      onSurface: ext.inkPrimary,
      onSurfaceVariant: ext.inkSecondary,
      outline: ext.borderHairline,
      outlineVariant: ext.borderControl,
      surfaceContainerLowest: ext.surfaceBase,
      surfaceContainerLow: ext.surfaceRaised,
      surfaceContainer: ext.surfaceElevated,
      surfaceContainerHigh: ext.surfaceElevated,
    );

    final textTheme =
        const TextTheme(
          displayLarge: TextStyle(
            fontSize: 40,
            height: 1.2,
            fontWeight: FontWeight.w700,
          ), // page-desktop
          displayMedium: TextStyle(
            fontSize: 28,
            height: 1.28,
            fontWeight: FontWeight.w700,
          ), // page-mobile
          displaySmall: TextStyle(
            fontSize: 24,
            height: 1.33,
            fontWeight: FontWeight.w700,
          ), // section
          titleLarge: TextStyle(
            fontSize: 20,
            height: 1.4,
            fontWeight: FontWeight.w600,
          ), // constructor-name
          titleMedium: TextStyle(
            fontSize: 18,
            height: 1.33,
            fontWeight: FontWeight.w600,
          ), // lot-name
          bodyLarge: TextStyle(
            fontSize: 16,
            height: 1.5,
            fontWeight: FontWeight.w400,
          ), // reading
          bodyMedium: TextStyle(
            fontSize: 14,
            height: 1.42,
            fontWeight: FontWeight.w400,
          ), // supporting
          labelLarge: TextStyle(
            fontSize: 14,
            height: 1.42,
            fontWeight: FontWeight.w600,
          ), // action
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
      extensions: <ThemeExtension<dynamic>>[ext],
      appBarTheme: AppBarTheme(
        backgroundColor: ext.isDark ? ext.surfaceBase : ext.headerStart,
        foregroundColor: ext.isDark ? ext.inkPrimary : ext.focusHeader,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: ext.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: ext.borderHairline),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: ext.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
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
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: ext.surfaceRaised,
        modalBackgroundColor: ext.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: ext.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: ext.borderHairline),
        ),
        textStyle: TextStyle(
          fontSize: 14,
          color: ext.inkPrimary,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: ext.isDark ? ext.surfaceElevated : ext.headerStart,
        contentTextStyle: TextStyle(
          color: ext.focusHeader,
          fontSize: 14,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStatePropertyAll(ext.surfaceElevated),
        dataRowColor: WidgetStatePropertyAll(ext.surfaceRaised),
        dividerThickness: 1,
        headingTextStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: ext.inkPrimary,
        ),
        dataTextStyle: TextStyle(
          fontSize: 14,
          color: ext.inkPrimary,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: ext.surfaceElevated,
        selectedColor: ext.infoBg,
        disabledColor: ext.borderHairline,
        labelStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: ext.inkPrimary,
        ),
        secondaryLabelStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: ext.infoInk,
        ),
        side: BorderSide(color: ext.borderHairline),
        shape: const StadiumBorder(),
      ),
      dividerTheme: DividerThemeData(
        color: ext.borderHairline,
        thickness: 1,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: ext.actionBlue,
        foregroundColor: ext.onAccent,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: ext.actionBlue,
          foregroundColor: ext.onAccent,
          disabledBackgroundColor: ext.borderHairline,
          disabledForegroundColor: ext.inkDisabled,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          minimumSize: const Size(48, 48), // touch-min
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: ext.actionBlue,
          foregroundColor: ext.onAccent,
          disabledBackgroundColor: ext.borderHairline,
          disabledForegroundColor: ext.inkDisabled,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          minimumSize: const Size(48, 48),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ext.inkPrimary,
          side: BorderSide(color: ext.borderHairline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          minimumSize: const Size(48, 48),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: ext.actionBlue,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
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
          borderSide: BorderSide(color: ext.focusLight, width: 2),
          borderRadius: BorderRadius.circular(12),
        ),
        errorBorder: OutlineInputBorder(
          borderSide: BorderSide(color: ext.danger),
          borderRadius: BorderRadius.circular(12),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderSide: BorderSide(color: ext.danger, width: 2),
          borderRadius: BorderRadius.circular(12),
        ),
        labelStyle: TextStyle(color: ext.inkSecondary),
        hintStyle: TextStyle(color: ext.inkDisabled),
        prefixIconColor: ext.inkDisabled,
        suffixIconColor: ext.inkDisabled,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: ext.inkSecondary,
        textColor: ext.inkPrimary,
        tileColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: ext.actionBlue,
        unselectedLabelColor: ext.inkSecondary,
        indicatorColor: ext.actionBlue,
        dividerColor: ext.borderHairline,
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        textStyle: TextStyle(
          fontSize: 14,
          color: ext.inkPrimary,
        ),
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(ext.surfaceRaised),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          side: WidgetStatePropertyAll(BorderSide(color: ext.borderHairline)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ),
    );
  }
}

extension SigoThemeContext on BuildContext {
  SigoThemeExtension get sigoTheme =>
      Theme.of(this).extension<SigoThemeExtension>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? SigoTheme.darkExtension
          : SigoTheme.lightExtension);
}
