import 'package:flutter/material.dart';

import '../../../../design_system/sigo_theme.dart';

/// Papel exibido no chip (tokens temáticos SIGO).
enum PapelChip { proprietario, administrador, operario, pendente }

/// Chip de papel com ícone + texto, `r=12`, borda 1px, padding 8h/4v.
class RoleChip extends StatelessWidget {
  final PapelChip papel;
  final String label;

  const RoleChip({super.key, required this.papel, required this.label});

  factory RoleChip.proprietario() =>
      const RoleChip(papel: PapelChip.proprietario, label: 'Proprietário');

  factory RoleChip.administrador() =>
      const RoleChip(papel: PapelChip.administrador, label: 'Administrador');

  factory RoleChip.operario() =>
      const RoleChip(papel: PapelChip.operario, label: 'Operário');

  factory RoleChip.pendente(String cargo) =>
      RoleChip(papel: PapelChip.pendente, label: 'Pendente · $cargo');

  /// Mapeia [Membro] (isOwner/isAdmin) para o chip da construtora.
  static PapelChip papelDe(bool isOwner, bool isAdmin) {
    if (isOwner) return PapelChip.proprietario;
    if (isAdmin) return PapelChip.administrador;
    return PapelChip.operario;
  }

  @override
  Widget build(BuildContext context) {
    final sigo = context.sigoTheme;
    late final Color bg;
    late final Color border;
    late final Color ink;
    late final IconData icon;
    switch (papel) {
      case PapelChip.proprietario:
        bg = sigo.isDark
            ? sigo.actionBlue.withValues(alpha: 0.16)
            : sigo.lotPausedBg;
        border = sigo.isDark
            ? sigo.actionBlue.withValues(alpha: 0.40)
            : sigo.lotPausedInk.withValues(alpha: 0.35);
        ink = sigo.isDark ? sigo.brandGold : sigo.lotPausedInk;
        icon = Icons.stars_rounded;
        break;
      case PapelChip.administrador:
        bg = sigo.lotCompleteBg;
        border = sigo.lotCompleteInk.withValues(alpha: 0.35);
        ink = sigo.lotCompleteInk;
        icon = Icons.admin_panel_settings;
        break;
      case PapelChip.pendente:
        bg = sigo.lotPausedBg;
        border = sigo.lotPausedInk.withValues(alpha: 0.35);
        ink = sigo.lotPausedInk;
        icon = Icons.hourglass_top_rounded;
        break;
      case PapelChip.operario:
        bg = sigo.surfaceElevated;
        border = sigo.borderHairline;
        ink = sigo.inkSecondary;
        icon = Icons.person;
        break;
    }
    return Semantics(
      label: label,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: ink),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  color: ink,
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
