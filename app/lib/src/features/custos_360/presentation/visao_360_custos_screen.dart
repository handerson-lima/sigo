import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../common_widgets/sigo_layout.dart';
import '../../../design_system/sigo_theme.dart';
import 'controllers/custos_360_controller.dart';
import '../domain/custo_lote_consolidado.dart';
import 'widgets/cubo_custo_card.dart';

class Visao360CustosScreen extends ConsumerWidget {
  final String construtoraId;
  final String obraId;

  const Visao360CustosScreen({
    super.key,
    required this.construtoraId,
    required this.obraId,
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sigo = context.sigoTheme;
    final resumoAsync = ref.watch(
      resumoCustosObraStreamProvider((
        construtoraId: construtoraId,
        obraId: obraId,
      )),
    );

    return SigoLayout(
      title: 'Visão 360º de Custos',
      activeRoute: '/construtoras/$construtoraId/obra/$obraId/custos-360',
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          tooltip: 'Recalcular Projeções',
          onPressed: () => ref.refresh(
            resumoCustosObraStreamProvider((
              construtoraId: construtoraId,
              obraId: obraId,
            )),
          ),
        ),
      ],
      child: resumoAsync.when(
        data: (resumo) {
          final totalGeralCents = resumo.totalGeralCents;

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(
                resumoCustosObraStreamProvider((
                  construtoraId: construtoraId,
                  obraId: obraId,
                )),
              );
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Card de Resumo Geral Executivo
                  _buildCardTotalObra(context, resumo),
                  const SizedBox(height: 20),

                  // Seção dos 4 Cubos de Custo
                  Text(
                    'Composição pelos 4 Cubos de Custo',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: sigo.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),

                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth > 700;
                      return GridView.count(
                        crossAxisCount: isWide ? 4 : 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        childAspectRatio: isWide ? 1.5 : 1.1,
                        children: [
                          CuboCustoCard(
                            cubo: CuboCusto.material,
                            valorCents: resumo.totalMateriaisCents,
                            totalReferenciaCents: totalGeralCents,
                          ),
                          CuboCustoCard(
                            cubo: CuboCusto.maoDeObra,
                            valorCents: resumo.totalMaoDeObraCents,
                            totalReferenciaCents: totalGeralCents,
                          ),
                          CuboCustoCard(
                            cubo: CuboCusto.despesaDireta,
                            valorCents: resumo.totalDespesasDiretasCents,
                            totalReferenciaCents: totalGeralCents,
                          ),
                          CuboCustoCard(
                            cubo: CuboCusto.rateioIndireto,
                            valorCents: resumo.totalDespesasIndiretasCents,
                            totalReferenciaCents: totalGeralCents,
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 24),

                  // Barra de Distribuição Percentual
                  if (totalGeralCents > 0) ...[
                    _buildBarraDistribuicao(context, resumo),
                    const SizedBox(height: 24),
                  ],

                  // Matriz de Lotes da Obra
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Matriz de Custos por Lote (${resumo.lotesCustos.length})',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: sigo.inkPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (resumo.lotesCustos.isEmpty)
                    Card(
                      elevation: sigo.isDark ? 0 : 1,
                      color: sigo.surfaceRaised,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: sigo.borderHairline),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(
                                Icons.layers_clear_outlined,
                                size: 48,
                                color: sigo.inkDisabled,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Nenhum lote cadastrado neste loteamento.',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: sigo.inkPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Cadastre lotes no módulo de Loteamentos/Lotes para apurar os 4 cubos.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: sigo.inkSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: resumo.lotesCustos.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final loteCusto = resumo.lotesCustos[index];
                        return _buildCardLote(
                          context,
                          loteCusto,
                          totalGeralCents,
                        );
                      },
                    ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          );
        },
        loading: () => const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Consolidando 4 cubos de custos...'),
            ],
          ),
        ),
        error: (err, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, color: sigo.danger, size: 48),
                const SizedBox(height: 12),
                Text(
                  'Erro ao carregar Visão 360: $err',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: sigo.inkPrimary),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () => ref.refresh(
                    resumoCustosObraStreamProvider((
                      construtoraId: construtoraId,
                      obraId: obraId,
                    )),
                  ),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Tentar Novamente'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCardTotalObra(BuildContext context, ResumoCustosObra resumo) {
    final sigo = context.sigoTheme;
    final orcamentoTotal = resumo.orcamentoTotalPrevistoCents;
    final totalGeral = resumo.totalGeralCents;
    final variancia = totalGeral - orcamentoTotal;
    final desvioPositivo = orcamentoTotal > 0 && totalGeral > orcamentoTotal;

    return Card(
      elevation: sigo.isDark ? 0 : 2,
      color: sigo.surfaceRaised,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: sigo.borderHairline),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [
              sigo.infoBg.withValues(alpha: sigo.isDark ? 0.25 : 0.5),
              sigo.surfaceRaised,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Custo Total Realizado do Loteamento',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: sigo.inkPrimary,
                  ),
                ),
                Text(
                  'Atualizado em ${_formatarData(resumo.apuradoEm)}',
                  style: TextStyle(
                    fontSize: 11,
                    color: sigo.inkSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _formatarMoeda(totalGeral),
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: sigo.actionBlue,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            Divider(height: 24, color: sigo.borderHairline),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Orçamento Previsto',
                      style: TextStyle(
                        fontSize: 12,
                        color: sigo.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _formatarMoeda(orcamentoTotal),
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: sigo.inkPrimary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Variação Orçamentária',
                      style: TextStyle(
                        fontSize: 12,
                        color: sigo.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _formatarMoeda(variancia.abs()),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: desvioPositivo
                            ? sigo.lotDelayedInk
                            : sigo.lotOnTimeInk,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBarraDistribuicao(
    BuildContext context,
    ResumoCustosObra resumo,
  ) {
    final sigo = context.sigoTheme;
    final total = resumo.totalGeralCents.toDouble();
    final pMat = resumo.totalMateriaisCents / total;
    final pMo = resumo.totalMaoDeObraCents / total;
    final pDd = resumo.totalDespesasDiretasCents / total;
    final pRi = resumo.totalDespesasIndiretasCents / total;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Distribuição Relativa dos Gastos',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: sigo.inkPrimary,
          ),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 18,
            child: Row(
              children: [
                if (pMat > 0)
                  Expanded(
                    flex: (pMat * 1000).toInt(),
                    child: Container(
                      color: CuboCustoCard.corParaCubo(
                        CuboCusto.material,
                        sigo,
                      ),
                    ),
                  ),
                if (pMo > 0)
                  Expanded(
                    flex: (pMo * 1000).toInt(),
                    child: Container(
                      color: CuboCustoCard.corParaCubo(
                        CuboCusto.maoDeObra,
                        sigo,
                      ),
                    ),
                  ),
                if (pDd > 0)
                  Expanded(
                    flex: (pDd * 1000).toInt(),
                    child: Container(
                      color: CuboCustoCard.corParaCubo(
                        CuboCusto.despesaDireta,
                        sigo,
                      ),
                    ),
                  ),
                if (pRi > 0)
                  Expanded(
                    flex: (pRi * 1000).toInt(),
                    child: Container(
                      color: CuboCustoCard.corParaCubo(
                        CuboCusto.rateioIndireto,
                        sigo,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCardLote(
    BuildContext context,
    CustoLoteConsolidado lote,
    int totalObraCents,
  ) {
    final sigo = context.sigoTheme;
    final percObra = totalObraCents > 0
        ? (lote.totalCustoLoteCents / totalObraCents.toDouble()) * 100.0
        : 0.0;

    final Color corBadge;
    final Color bgBadge;
    final String textoBadge;
    if (lote.estourado) {
      corBadge = sigo.lotDelayedInk;
      bgBadge = sigo.lotDelayedBg;
      textoBadge = 'Estourado';
    } else if (lote.emAlerta) {
      corBadge = sigo.lotPausedInk;
      bgBadge = sigo.lotPausedBg;
      textoBadge = 'Alerta';
    } else if (lote.orcamentoPrevistoCents > 0) {
      corBadge = sigo.lotOnTimeInk;
      bgBadge = sigo.lotOnTimeBg;
      textoBadge = 'No Orçamento';
    } else {
      corBadge = sigo.inkSecondary;
      bgBadge = sigo.surfaceElevated;
      textoBadge = 'Sem Meta';
    }

    return Card(
      elevation: sigo.isDark ? 0 : 1.5,
      color: sigo.surfaceRaised,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: sigo.borderHairline),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          context.go(
            '/construtoras/$construtoraId/obra/$obraId/custos-360/lotes/${lote.loteId}',
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      lote.loteNome,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: sigo.inkPrimary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: bgBadge,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: corBadge.withValues(alpha: 0.35),
                        width: 0.5,
                      ),
                    ),
                    child: Text(
                      textoBadge,
                      style: TextStyle(
                        color: corBadge,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Realizado',
                        style: TextStyle(
                          fontSize: 11,
                          color: sigo.inkSecondary,
                        ),
                      ),
                      Text(
                        _formatarMoeda(lote.totalCustoLoteCents),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: sigo.inkPrimary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Participação no Loteamento',
                        style: TextStyle(
                          fontSize: 11,
                          color: sigo.inkSecondary,
                        ),
                      ),
                      Text(
                        '${percObra.toStringAsFixed(1)}%',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: sigo.inkPrimary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Barra de progresso do orçamento
              if (lote.orcamentoPrevistoCents > 0) ...[
                LinearProgressIndicator(
                  value: lote.percentualConsumido.clamp(0.0, 1.0),
                  color: corBadge,
                  backgroundColor: sigo.borderHairline,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(3),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Meta: ${_formatarMoeda(lote.orcamentoPrevistoCents)}',
                      style: TextStyle(
                        fontSize: 11,
                        color: sigo.inkSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      '${(lote.percentualConsumido * 100).toStringAsFixed(1)}% consumido',
                      style: TextStyle(
                        fontSize: 11,
                        color: corBadge,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ],
              Divider(height: 18, color: sigo.borderHairline),
              // Mini indicadores dos 4 cubos
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _miniCuboIndicator(
                      sigo,
                      'Mat',
                      lote.materiaisCents,
                      CuboCustoCard.corParaCubo(CuboCusto.material, sigo),
                    ),
                    const SizedBox(width: 8),
                    _miniCuboIndicator(
                      sigo,
                      'M.O.',
                      lote.maoDeObraCents,
                      CuboCustoCard.corParaCubo(CuboCusto.maoDeObra, sigo),
                    ),
                    const SizedBox(width: 8),
                    _miniCuboIndicator(
                      sigo,
                      'Dir',
                      lote.despesasDiretasCents,
                      CuboCustoCard.corParaCubo(CuboCusto.despesaDireta, sigo),
                    ),
                    const SizedBox(width: 8),
                    _miniCuboIndicator(
                      sigo,
                      'Ind',
                      lote.rateioIndiretoCents,
                      CuboCustoCard.corParaCubo(CuboCusto.rateioIndireto, sigo),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.chevron_right,
                      color: sigo.inkDisabled,
                      size: 18,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _miniCuboIndicator(
    SigoThemeExtension sigo,
    String label,
    int cents,
    Color color,
  ) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          '$label: ${_formatarMoeda(cents)}',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: sigo.inkSecondary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  String _formatarData(DateTime data) {
    final d = data.day.toString().padLeft(2, '0');
    final m = data.month.toString().padLeft(2, '0');
    final y = data.year;
    final h = data.hour.toString().padLeft(2, '0');
    final min = data.minute.toString().padLeft(2, '0');
    return '$d/$m/$y às $h:$min';
  }
}
