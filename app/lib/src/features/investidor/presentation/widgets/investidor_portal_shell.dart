import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../routing/investidor_routes.dart';
import '../theme/investidor_theme.dart';

/// Fundo atmosférico com gradiente e traços geométricos próprios do Portal do
/// Investidor (linhas arquitetônicas douradas em Obsidian; curvas ciano-menta em Aurora).
class InvestidorAtmosphericBackdrop extends StatelessWidget {
  final Widget child;
  final BorderRadius? borderRadius;

  const InvestidorAtmosphericBackdrop({
    super.key,
    required this.child,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final inv = context.investidorTheme;
    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.zero,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [inv.heroStart, inv.heroEnd],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: CustomPaint(
          painter: _AtmosphericGeometryPainter(
            isDark: inv.isDark,
            glowPrimary: inv.heroGlowPrimary,
            glowSecondary: inv.heroGlowSecondary,
            accentColor: inv.isDark
                ? inv.accentPrimary
                : const Color(0xFF38BDF8),
            secondaryStroke: inv.isDark
                ? const Color(0xFF34D399)
                : inv.accentSecondary,
          ),
          child: child,
        ),
      ),
    );
  }
}

class _AtmosphericGeometryPainter extends CustomPainter {
  final bool isDark;
  final Color glowPrimary;
  final Color glowSecondary;
  final Color accentColor;
  final Color secondaryStroke;

  const _AtmosphericGeometryPainter({
    required this.isDark,
    required this.glowPrimary,
    required this.glowSecondary,
    required this.accentColor,
    required this.secondaryStroke,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final primaryGlowPaint = Paint()
      ..shader = RadialGradient(
        colors: [glowPrimary, glowPrimary.withValues(alpha: 0)],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.2, size.height * 0.18),
          radius: math.max(size.width, size.height) * 0.58,
        ),
      );
    canvas.drawRect(Offset.zero & size, primaryGlowPaint);

    final secondaryGlowPaint = Paint()
      ..shader = RadialGradient(
        colors: [glowSecondary, glowSecondary.withValues(alpha: 0)],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.85, size.height * 0.82),
          radius: math.max(size.width, size.height) * 0.52,
        ),
      );
    canvas.drawRect(Offset.zero & size, secondaryGlowPaint);

    if (isDark) {
      final linePaint = Paint()
        ..color = accentColor.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1;
      final softLinePaint = Paint()
        ..color = accentColor.withValues(alpha: 0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;

      final horizon = Path()
        ..moveTo(0, size.height * 0.74)
        ..lineTo(size.width * 0.36, size.height * 0.54)
        ..lineTo(size.width * 0.68, size.height * 0.66)
        ..lineTo(size.width, size.height * 0.38);
      canvas.drawPath(horizon, linePaint);

      final towerA = Path()
        ..moveTo(size.width * 0.1, size.height)
        ..lineTo(size.width * 0.1, size.height * 0.42)
        ..lineTo(size.width * 0.26, size.height * 0.31)
        ..lineTo(size.width * 0.42, size.height * 0.42)
        ..lineTo(size.width * 0.42, size.height);
      canvas.drawPath(towerA, softLinePaint);

      final towerB = Path()
        ..moveTo(size.width * 0.54, size.height)
        ..lineTo(size.width * 0.54, size.height * 0.28)
        ..lineTo(size.width * 0.74, size.height * 0.18)
        ..lineTo(size.width * 0.9, size.height * 0.28)
        ..lineTo(size.width * 0.9, size.height);
      canvas.drawPath(towerB, softLinePaint);

      canvas.drawCircle(
        Offset(size.width * 0.74, size.height * 0.18),
        3.5,
        Paint()..color = accentColor.withValues(alpha: 0.55),
      );
      canvas.drawCircle(
        Offset(size.width * 0.26, size.height * 0.31),
        3.5,
        Paint()..color = secondaryStroke.withValues(alpha: 0.55),
      );
    } else {
      final ringPaint = Paint()
        ..color = accentColor.withValues(alpha: 0.20)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;
      final secondaryRingPaint = Paint()
        ..color = secondaryStroke.withValues(alpha: 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;

      final center = Offset(size.width * 0.82, size.height * 0.24);
      canvas.drawCircle(center, size.shortestSide * 0.32, ringPaint);
      canvas.drawCircle(center, size.shortestSide * 0.21, secondaryRingPaint);

      final curve = Path()
        ..moveTo(0, size.height * 0.82)
        ..quadraticBezierTo(
          size.width * 0.32,
          size.height * 0.66,
          size.width * 0.58,
          size.height * 0.74,
        )
        ..quadraticBezierTo(
          size.width * 0.82,
          size.height * 0.81,
          size.width,
          size.height * 0.58,
        );
      canvas.drawPath(curve, ringPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _AtmosphericGeometryPainter oldDelegate) {
    return oldDelegate.isDark != isDark ||
        oldDelegate.glowPrimary != glowPrimary ||
        oldDelegate.glowSecondary != glowSecondary ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.secondaryStroke != secondaryStroke;
  }
}

/// Shell exclusivo do Portal do Investidor (desacoplado da sidebar ERP do SIGO).
///
/// Em viewports largas (`>= 900px`), renderiza Top Header horizontal com abas
/// e alternador de tema; em viewports menores (`< 900px`), exibe cabeçalho
/// temático compacto e `NavigationBar` inferior.
class InvestidorPortalShell extends StatelessWidget {
  final int selectedIndex;
  final String title;
  final Widget body;
  final VoidCallback onSignOut;
  final Widget? leading;
  final Key? sairButtonKey;
  final String? userName;
  final bool showImmersiveHeader;

  const InvestidorPortalShell({
    super.key,
    required this.selectedIndex,
    required this.title,
    required this.body,
    required this.onSignOut,
    this.leading,
    this.sairButtonKey,
    this.userName,
    this.showImmersiveHeader = false,
  });

  static const _destinations = [
    _PortalDestination(
      label: 'Início',
      route: InvestidorPaths.dashboard,
      icon: Icons.home_outlined,
      selectedIcon: Icons.home,
    ),
    _PortalDestination(
      label: 'Documentos',
      route: InvestidorPaths.documentos,
      icon: Icons.folder_outlined,
      selectedIcon: Icons.folder,
    ),
    _PortalDestination(
      label: 'Perfil',
      route: InvestidorPaths.perfil,
      icon: Icons.person_outline,
      selectedIcon: Icons.person,
    ),
  ];

  void _navigate(BuildContext context, int index) {
    final router = GoRouter.maybeOf(context);
    if (router == null) return;
    router.go(_destinations[index].route);
  }

  @override
  Widget build(BuildContext context) {
    final inv = context.investidorTheme;
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 900;

    if (isDesktop) {
      return Scaffold(
        backgroundColor: inv.surfaceBase,
        body: Column(
          children: [
            _DesktopHeader(
              title: title,
              selectedIndex: selectedIndex,
              onSelectTab: (index) => _navigate(context, index),
              onSignOut: onSignOut,
              leading: leading,
              sairButtonKey: sairButtonKey,
              userName: userName,
            ),
            Expanded(child: body),
          ],
        ),
      );
    }

    final useDarkMobileBar = inv.isDark || showImmersiveHeader;
    final barBg = inv.isDark ? inv.surfaceBase : inv.heroStart;
    final barFg = inv.isDark ? inv.inkPrimary : inv.heroInk;

    return Scaffold(
      backgroundColor: inv.surfaceBase,
      appBar: AppBar(
        backgroundColor: barBg,
        foregroundColor: barFg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: leading,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leading == null) ...[
              Container(
                width: 30,
                height: 30,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: (inv.isDark
                            ? inv.accentPrimary
                            : const Color(0xFF38BDF8))
                        .withValues(alpha: 0.45),
                  ),
                ),
                child: Image.asset(
                  'assets/images/sigo_icon.png',
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(width: 10),
            ],
            Flexible(
              child: Text(
                title,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: barFg,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        actions: [
          InvestidorThemeToggleButton(
            onDarkHero: useDarkMobileBar,
            compact: true,
          ),
          const SizedBox(width: 4),
          IconButton(
            key: sairButtonKey,
            tooltip: 'Sair',
            icon: Icon(Icons.logout, color: barFg),
            onPressed: onSignOut,
          ),
          const SizedBox(width: 4),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: inv.isDark
                ? inv.borderHairline
                : Colors.white.withValues(alpha: 0.12),
          ),
        ),
      ),
      body: body,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: inv.surfaceRaised,
          border: Border(top: BorderSide(color: inv.borderHairline)),
        ),
        child: NavigationBar(
          selectedIndex: selectedIndex,
          onDestinationSelected: (index) => _navigate(context, index),
          destinations: [
            for (final dest in _destinations)
              NavigationDestination(
                icon: Icon(dest.icon),
                selectedIcon: Icon(dest.selectedIcon),
                label: dest.label,
              ),
          ],
        ),
      ),
    );
  }
}

class _DesktopHeader extends StatelessWidget {
  final String title;
  final int selectedIndex;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onSignOut;
  final Widget? leading;
  final Key? sairButtonKey;
  final String? userName;

  const _DesktopHeader({
    required this.title,
    required this.selectedIndex,
    required this.onSelectTab,
    required this.onSignOut,
    this.leading,
    this.sairButtonKey,
    this.userName,
  });

  @override
  Widget build(BuildContext context) {
    final inv = context.investidorTheme;
    final headerBg = inv.isDark ? inv.surfaceBase : inv.heroStart;
    final headerInk = inv.isDark ? inv.inkPrimary : inv.heroInk;
    final headerMuted = inv.isDark ? inv.inkMuted : inv.heroMuted;
    final pillAccent = inv.isDark ? inv.accentPrimary : const Color(0xFF38BDF8);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: inv.isDark
              ? [inv.surfaceBase, inv.surfaceRaised]
              : [inv.heroStart, inv.heroEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border(
          bottom: BorderSide(
            color: inv.isDark
                ? inv.borderHairline
                : Colors.white.withValues(alpha: 0.12),
          ),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Row(
            children: [
              if (leading != null) ...[
                Theme(
                  data: Theme.of(context).copyWith(
                    iconTheme: IconThemeData(color: headerInk),
                  ),
                  child: leading!,
                ),
                const SizedBox(width: 8),
              ],
              Container(
                width: 36,
                height: 36,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: headerBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: pillAccent.withValues(alpha: 0.45),
                  ),
                ),
                child: Image.asset(
                  'assets/images/sigo_icon.png',
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: headerInk,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'SIGO • Portal do Investidor',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: headerMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: inv.isDark ? 0.04 : 0.08),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: Colors.white.withValues(
                      alpha: inv.isDark ? 0.08 : 0.14,
                    ),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < InvestidorPortalShell._destinations.length; i++)
                      _DesktopNavPill(
                        destination: InvestidorPortalShell._destinations[i],
                        selected: i == selectedIndex,
                        isDark: inv.isDark,
                        accent: inv.accentPrimary,
                        onAccent: inv.onAccent,
                        headerInk: headerInk,
                        headerMuted: headerMuted,
                        onTap: () => onSelectTab(i),
                      ),
                  ],
                ),
              ),
              const Spacer(),
              if (userName != null &&
                  userName!.trim().isNotEmpty &&
                  MediaQuery.sizeOf(context).width >= 1120) ...[
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 160),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        userName!.trim(),
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: headerInk,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Investidor',
                        style: TextStyle(
                          color: inv.isDark
                              ? inv.positiveInk
                              : const Color(0xFF6EE7B7),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
              ],
              const InvestidorThemeToggleButton(onDarkHero: true),
              const SizedBox(width: 10),
              Tooltip(
                message: 'Sair',
                child: OutlinedButton.icon(
                  key: sairButtonKey,
                  onPressed: onSignOut,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: headerInk,
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.22),
                    ),
                    minimumSize: const Size(44, 40),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  icon: Icon(Icons.logout, size: 16, color: headerInk),
                  label: Text(
                    'Sair',
                    style: TextStyle(
                      color: headerInk,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DesktopNavPill extends StatelessWidget {
  final _PortalDestination destination;
  final bool selected;
  final bool isDark;
  final Color accent;
  final Color onAccent;
  final Color headerInk;
  final Color headerMuted;
  final VoidCallback onTap;

  const _DesktopNavPill({
    required this.destination,
    required this.selected,
    required this.isDark,
    required this.accent,
    required this.onAccent,
    required this.headerInk,
    required this.headerMuted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? (isDark ? accent.withValues(alpha: 0.16) : Colors.white.withValues(alpha: 0.18))
        : Colors.transparent;
    final fg = selected
        ? (isDark ? accent : headerInk)
        : headerMuted;

    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: selected && isDark
              ? Border.all(color: accent.withValues(alpha: 0.45))
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              selected ? destination.selectedIcon : destination.icon,
              size: 16,
              color: fg,
            ),
            const SizedBox(width: 6),
            Text(
              destination.label,
              style: TextStyle(
                color: fg,
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PortalDestination {
  final String label;
  final String route;
  final IconData icon;
  final IconData selectedIcon;

  const _PortalDestination({
    required this.label,
    required this.route,
    required this.icon,
    required this.selectedIcon,
  });
}
