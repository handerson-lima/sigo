import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../domain/investidor_models.dart';
import '../theme/investidor_theme.dart';

/// Card que exibe os dados financeiros de um [Aporte] e a contagem regressiva
/// até o vencimento, adaptado aos temas Obsidian Private e Aurora Glass.
class AporteCountdownCard extends StatelessWidget {
  final Aporte aporte;
  final VoidCallback? onTapLote;

  /// Data de referência opcional para tornar o cálculo determinístico em testes.
  final DateTime? referencia;

  const AporteCountdownCard({
    super.key,
    required this.aporte,
    this.onTapLote,
    this.referencia,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final inv = context.investidorTheme;
    final currencyFormat = NumberFormat.currency(
      locale: 'pt_BR',
      symbol: r'R$',
    );
    final percentFormat = NumberFormat('#,##0.##', 'pt_BR');
    final dateFormat = DateFormat('dd/MM/yyyy');

    final statusVisual = _statusVisual(aporte.status, inv);
    final countdown = _buildCountdownState(inv);

    return Container(
      decoration: BoxDecoration(
        color: inv.surfaceRaised,
        borderRadius: BorderRadius.circular(inv.cardRadius),
        border: Border.all(color: inv.borderHairline),
        boxShadow: inv.isDark
            ? null
            : [
                BoxShadow(
                  color: inv.inkPrimary.withValues(alpha: 0.04),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    aporte.loteIdentificacao,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: inv.inkPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusVisual.background,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: statusVisual.border),
                  ),
                  child: Text(
                    aporte.status.label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: statusVisual.foreground,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              key: Key('countdown-badge-${aporte.id}'),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: countdown.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: countdown.border),
              ),
              child: Row(
                children: [
                  Icon(countdown.icon, size: 18, color: countdown.foreground),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      countdown.label,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: countdown.foreground,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  Text(
                    'Venc.: ${dateFormat.format(aporte.dataVencimento)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: countdown.foreground,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: inv.isDark ? inv.surfaceElevated : inv.surfaceBase,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: inv.borderHairline),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _MetricItem(
                          label: 'Valor Aportado',
                          value: currencyFormat.format(aporte.valorAportado),
                          inv: inv,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _MetricItem(
                          label: 'Taxa de Retorno',
                          value:
                              '${percentFormat.format(aporte.taxaRetornoPercentual)}%',
                          inv: inv,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Divider(height: 1, color: inv.borderHairline),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _MetricItem(
                          label: 'Lucro Estimado',
                          value: currencyFormat.format(aporte.lucroEstimado),
                          inv: inv,
                          valueColor: inv.positiveInk,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _MetricItem(
                          label: 'Valor Total a Receber',
                          value: currencyFormat.format(aporte.valorTotalReceber),
                          inv: inv,
                          valueColor: inv.accentPrimary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton.icon(
                onPressed: onTapLote,
                icon: const Icon(Icons.engineering_outlined, size: 18),
                label: const Text('Acompanhar obra'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  _BadgeVisual _statusVisual(
    StatusAporte status,
    InvestidorThemeExtension inv,
  ) {
    switch (status) {
      case StatusAporte.ativo:
        return _BadgeVisual(
          background: inv.positiveBg,
          foreground: inv.positiveInk,
          border: inv.positiveInk.withValues(alpha: 0.25),
        );
      case StatusAporte.vencendo:
        return _BadgeVisual(
          background: inv.warningBg,
          foreground: inv.warningInk,
          border: inv.warningInk.withValues(alpha: 0.25),
        );
      case StatusAporte.liquidado:
      case StatusAporte.renovado:
        return _BadgeVisual(
          background: inv.infoBg,
          foreground: inv.infoInk,
          border: inv.infoInk.withValues(alpha: 0.25),
        );
    }
  }

  _CountdownVisual _buildCountdownState(InvestidorThemeExtension inv) {
    if (aporte.status == StatusAporte.liquidado) {
      return _CountdownVisual(
        label: 'Aporte liquidado',
        background: inv.infoBg,
        foreground: inv.infoInk,
        border: inv.infoInk.withValues(alpha: 0.25),
        icon: Icons.check_circle_outline,
      );
    }
    if (aporte.status == StatusAporte.renovado) {
      return _CountdownVisual(
        label: 'Aporte renovado',
        background: inv.infoBg,
        foreground: inv.infoInk,
        border: inv.infoInk.withValues(alpha: 0.25),
        icon: Icons.autorenew,
      );
    }

    final dias = aporte.diasRestantes(referencia: referencia);
    if (dias < 0) {
      return _CountdownVisual(
        label: 'Vencido há ${dias.abs()} dias',
        background: inv.dangerBg,
        foreground: inv.dangerInk,
        border: inv.dangerInk.withValues(alpha: 0.35),
        icon: Icons.error_outline,
      );
    }
    if (dias == 0) {
      return _CountdownVisual(
        label: 'Vence hoje',
        background: inv.dangerBg,
        foreground: inv.dangerInk,
        border: inv.dangerInk.withValues(alpha: 0.35),
        icon: Icons.warning_amber_rounded,
      );
    }

    final textoDias = dias == 1 ? 'Falta 1 dia' : 'Faltam $dias dias';
    if (aporte.isVencendoEm30Dias(referencia: referencia)) {
      return _CountdownVisual(
        label: textoDias,
        background: inv.warningBg,
        foreground: inv.warningInk,
        border: inv.warningInk.withValues(alpha: 0.35),
        icon: Icons.schedule,
      );
    }

    return _CountdownVisual(
      label: textoDias,
      background: inv.positiveBg,
      foreground: inv.positiveInk,
      border: inv.positiveInk.withValues(alpha: 0.25),
      icon: Icons.calendar_today_outlined,
    );
  }
}

class _MetricItem extends StatelessWidget {
  final String label;
  final String value;
  final InvestidorThemeExtension inv;
  final Color? valueColor;

  const _MetricItem({
    required this.label,
    required this.value,
    required this.inv,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.bodySmall?.copyWith(color: inv.inkMuted),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: textTheme.bodyLarge?.copyWith(
            color: valueColor ?? inv.inkPrimary,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _BadgeVisual {
  final Color background;
  final Color foreground;
  final Color border;

  const _BadgeVisual({
    required this.background,
    required this.foreground,
    required this.border,
  });
}

class _CountdownVisual extends _BadgeVisual {
  final String label;
  final IconData icon;

  const _CountdownVisual({
    required this.label,
    required super.background,
    required super.foreground,
    required super.border,
    required this.icon,
  });
}
