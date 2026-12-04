import 'package:flutter/material.dart';

import '../design_system/sigo_theme.dart';

class SigoModuleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const SigoModuleCard({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final sigo = context.sigoTheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 180,
        height: 180,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        decoration: BoxDecoration(
          color: sigo.surfaceRaised,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: sigo.borderHairline),
          boxShadow: sigo.isDark
              ? null
              : [
                  BoxShadow(
                    color: sigo.inkPrimary.withValues(alpha: 0.05),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: sigo.actionBlue.withValues(
                  alpha: sigo.isDark ? 0.16 : 0.12,
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 30, color: sigo.actionBlue),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: sigo.inkPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
