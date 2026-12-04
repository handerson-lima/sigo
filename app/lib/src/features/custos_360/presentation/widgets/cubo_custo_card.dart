import 'package:flutter/material.dart';

import '../../../../design_system/sigo_theme.dart';
import '../../domain/custo_lote_consolidado.dart';

class CuboCustoCard extends StatelessWidget {
  final CuboCusto cubo;
  final int valorCents;
  final int totalReferenciaCents;
  final VoidCallback? onTap;

  const CuboCustoCard({
    super.key,
    required this.cubo,
    required this.valorCents,
    required this.totalReferenciaCents,
    this.onTap,
  });

  String _formatarMoeda(int cents) {
    final valor = cents / 100.0;
    final valorStr = valor.toStringAsFixed(2).replaceAll('.', ',');
    final partes = valorStr.split(',');
    final inteira = partes[0].replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
    return 'R\$ $inteira,${partes[1]}';
  }

  static Color corParaCubo(CuboCusto cubo, SigoThemeExtension sigo) =>
      switch (cubo) {
        CuboCusto.material => sigo.lotPausedInk,
        CuboCusto.maoDeObra => sigo.lotCompleteInk,
        CuboCusto.despesaDireta => sigo.actionBlue,
        CuboCusto.rateioIndireto => sigo.lotOnTimeInk,
      };

  static IconData iconeParaCubo(CuboCusto cubo) => switch (cubo) {
    CuboCusto.material => Icons.inventory_2_outlined,
    CuboCusto.maoDeObra => Icons.groups_outlined,
    CuboCusto.despesaDireta => Icons.receipt_long_outlined,
    CuboCusto.rateioIndireto => Icons.pie_chart_outline_rounded,
  };

  (Color, IconData, String) _configCubo(SigoThemeExtension sigo) {
    final cor = corParaCubo(cubo, sigo);
    final icone = iconeParaCubo(cubo);
    final subtitulo = switch (cubo) {
      CuboCusto.material => 'Almoxarifado',
      CuboCusto.maoDeObra => 'Equipes e Diárias',
      CuboCusto.despesaDireta => 'Lançamentos Diretos',
      CuboCusto.rateioIndireto => 'Despesas Comuns',
    };
    return (cor, icone, subtitulo);
  }

  @override
  Widget build(BuildContext context) {
    final sigo = context.sigoTheme;
    final (cor, icone, subtitulo) = _configCubo(sigo);
    final percentual = totalReferenciaCents > 0
        ? (valorCents / totalReferenciaCents.toDouble()) * 100.0
        : 0.0;

    return Card(
      elevation: sigo.isDark ? 0 : 1.5,
      color: sigo.surfaceRaised,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: sigo.borderHairline),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: 170,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: cor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(icone, color: cor, size: 20),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: cor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${percentual.toStringAsFixed(1)}%',
                          style: TextStyle(
                            color: cor,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                            fontFeatures: const [
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    cubo.label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: sigo.inkPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    subtitulo,
                    style: TextStyle(fontSize: 10, color: sigo.inkSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatarMoeda(valorCents),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: cor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
