import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../design_system/sigo_theme.dart';
import '../../domain/investidor_models.dart';

/// Card mobile-first que exibe os dados financeiros de um [Aporte] e a
/// contagem regressiva até o vencimento.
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
    final sigo = theme.extension<SigoThemeExtension>() ?? SigoTheme.extension;
    final currencyFormat = NumberFormat.currency(
      locale: 'pt_BR',
      symbol: r'R$',
    );
    final percentFormat = NumberFormat('#,##0.##', 'pt_BR');
    final dateFormat = DateFormat('dd/MM/yyyy');

    final statusVisual = _statusVisual(aporte.status, sigo);
    final countdown = _buildCountdownState(sigo);

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: sigo.surfaceRaised,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: sigo.borderHairline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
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
                      color: sigo.inkPrimary,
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
                  ),
                  child: Text(
                    aporte.status.label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: statusVisual.foreground,
                      fontWeight: FontWeight.w600,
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
                borderRadius: BorderRadius.circular(8),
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
                      ),
                    ),
                  ),
                  Text(
                    'Venc.: ${dateFormat.format(aporte.dataVencimento)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: countdown.foreground,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _MetricItem(
                    label: 'Valor Aportado',
                    value: currencyFormat.format(aporte.valorAportado),
                    sigo: sigo,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MetricItem(
                    label: 'Taxa de Retorno',
                    value:
                        '${percentFormat.format(aporte.taxaRetornoPercentual)}%',
                    sigo: sigo,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _MetricItem(
                    label: 'Lucro Estimado',
                    value: currencyFormat.format(aporte.lucroEstimado),
                    sigo: sigo,
                    valueColor: sigo.lotOnTimeInk,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MetricItem(
                    label: 'Valor Total a Receber',
                    value: currencyFormat.format(aporte.valorTotalReceber),
                    sigo: sigo,
                    valueColor: sigo.actionBlue,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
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

  _BadgeVisual _statusVisual(StatusAporte status, SigoThemeExtension sigo) {
    switch (status) {
      case StatusAporte.ativo:
        return _BadgeVisual(
          background: sigo.lotOnTimeBg,
          foreground: sigo.lotOnTimeInk,
          border: sigo.lotOnTimeBg,
        );
      case StatusAporte.vencendo:
        return _BadgeVisual(
          background: sigo.lotPausedBg,
          foreground: sigo.lotPausedInk,
          border: sigo.lotPausedBg,
        );
      case StatusAporte.liquidado:
      case StatusAporte.renovado:
        return _BadgeVisual(
          background: sigo.lotCompleteBg,
          foreground: sigo.lotCompleteInk,
          border: sigo.lotCompleteBg,
        );
    }
  }

  _CountdownVisual _buildCountdownState(SigoThemeExtension sigo) {
    if (aporte.status == StatusAporte.liquidado) {
      return _CountdownVisual(
        label: 'Aporte liquidado',
        background: sigo.lotCompleteBg,
        foreground: sigo.lotCompleteInk,
        border: sigo.lotCompleteInk.withValues(alpha: 0.2),
        icon: Icons.check_circle_outline,
      );
    }
    if (aporte.status == StatusAporte.renovado) {
      return _CountdownVisual(
        label: 'Aporte renovado',
        background: sigo.lotCompleteBg,
        foreground: sigo.lotCompleteInk,
        border: sigo.lotCompleteInk.withValues(alpha: 0.2),
        icon: Icons.autorenew,
      );
    }

    final dias = aporte.diasRestantes(referencia: referencia);
    if (dias < 0) {
      return _CountdownVisual(
        label: 'Vencido há ${dias.abs()} dias',
        background: sigo.lotDelayedBg,
        foreground: sigo.lotDelayedInk,
        border: sigo.danger.withValues(alpha: 0.35),
        icon: Icons.error_outline,
      );
    }
    if (dias == 0) {
      return _CountdownVisual(
        label: 'Vence hoje',
        background: sigo.lotDelayedBg,
        foreground: sigo.lotDelayedInk,
        border: sigo.danger.withValues(alpha: 0.35),
        icon: Icons.warning_amber_rounded,
      );
    }

    final textoDias = dias == 1 ? 'Falta 1 dia' : 'Faltam $dias dias';
    if (aporte.isVencendoEm30Dias(referencia: referencia)) {
      return _CountdownVisual(
        label: textoDias,
        background: sigo.lotPausedBg,
        foreground: sigo.lotPausedInk,
        border: sigo.brandGold.withValues(alpha: 0.55),
        icon: Icons.schedule,
      );
    }

    return _CountdownVisual(
      label: textoDias,
      background: sigo.lotOnTimeBg,
      foreground: sigo.lotOnTimeInk,
      border: sigo.lotOnTimeInk.withValues(alpha: 0.2),
      icon: Icons.calendar_today_outlined,
    );
  }
}

class _MetricItem extends StatelessWidget {
  final String label;
  final String value;
  final SigoThemeExtension sigo;
  final Color? valueColor;

  const _MetricItem({
    required this.label,
    required this.value,
    required this.sigo,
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
          style: textTheme.bodySmall?.copyWith(color: sigo.inkSecondary),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: textTheme.bodyLarge?.copyWith(
            color: valueColor ?? sigo.inkPrimary,
            fontWeight: FontWeight.w700,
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
