import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../common_widgets/sigo_layout.dart';
import '../../../design_system/sigo_theme.dart';
import '../data/compras_repository.dart';
import '../domain/compra_nf.dart';

enum FiltroCompra { todas, abertas, pagas, recebidas, atrasadas }

class ComprasListScreen extends ConsumerStatefulWidget {
  final String construtoraId;
  final String obraId;

  const ComprasListScreen({
    super.key,
    required this.construtoraId,
    required this.obraId,
  });

  @override
  ConsumerState<ComprasListScreen> createState() => _ComprasListScreenState();
}

class _ComprasListScreenState extends ConsumerState<ComprasListScreen> {
  final _searchController = TextEditingController();
  FiltroCompra _filtroSelecionado = FiltroCompra.todas;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sigo = context.sigoTheme;
    final comprasAsync = ref.watch(
      comprasObraStreamProvider((
        construtoraId: widget.construtoraId,
        obraId: widget.obraId,
      )),
    );

    return SigoLayout(
      title: 'Compras e Notas Fiscais',
      activeRoute:
          '/construtoras/${widget.construtoraId}/obra/${widget.obraId}/compras',
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: sigo.actionBlue,
        foregroundColor: sigo.onAccent,
        onPressed: () {
          context.push(
            '/construtoras/${widget.construtoraId}/obra/${widget.obraId}/compras/nova',
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Nova Compra / NF'),
      ),
      child: comprasAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) =>
            Center(child: Text('Erro ao carregar compras: $err')),
        data: (compras) {
          // Métricas Consolidadas
          final totalCompradoCents = compras
              .where((c) => c.status != StatusCompra.cancelado)
              .fold<int>(0, (acc, c) => acc + c.totalCompraCents);

          final totalPagoCents = compras
              .where((c) => c.status != StatusCompra.cancelado)
              .fold<int>(0, (acc, c) => acc + c.totalPagoCents);

          final saldoDevedorCents = compras
              .where((c) => c.status != StatusCompra.cancelado)
              .fold<int>(0, (acc, c) => acc + c.saldoDevedorCents);

          // Filtragem
          final busca = _searchController.text.trim().toLowerCase();
          final comprasFiltradas = compras.where((c) {
            if (busca.isNotEmpty) {
              final matchNf = c.numeroNf.toLowerCase().contains(busca);
              final matchForn = c.fornecedorNome.toLowerCase().contains(busca);
              if (!matchNf && !matchForn) return false;
            }

            return switch (_filtroSelecionado) {
              FiltroCompra.todas => true,
              FiltroCompra.abertas =>
                c.status == StatusCompra.aberto ||
                    c.status == StatusCompra.parcial,
              FiltroCompra.pagas => c.status == StatusCompra.pago,
              FiltroCompra.recebidas =>
                c.statusRecebimento == StatusRecebimentoCompra.recebido,
              FiltroCompra.atrasadas => c.isAtrasada,
            };
          }).toList();

          return Column(
            children: [
              // Top Cards de Métricas
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildMetricCard(
                        'Total Comprado',
                        'R\$ ${(totalCompradoCents / 100.0).toStringAsFixed(2)}',
                        sigo.lotCompleteBg,
                        sigo.lotCompleteInk,
                        sigo,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildMetricCard(
                        'Total Pago',
                        'R\$ ${(totalPagoCents / 100.0).toStringAsFixed(2)}',
                        sigo.lotOnTimeBg,
                        sigo.lotOnTimeInk,
                        sigo,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildMetricCard(
                        'A Pagar',
                        'R\$ ${(saldoDevedorCents / 100.0).toStringAsFixed(2)}',
                        saldoDevedorCents > 0
                            ? sigo.lotDelayedBg
                            : sigo.lotOnTimeBg,
                        saldoDevedorCents > 0
                            ? sigo.lotDelayedInk
                            : sigo.lotOnTimeInk,
                        sigo,
                      ),
                    ),
                  ],
                ),
              ),

              // Barra de Busca e Filtros
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Buscar por número de NF ou fornecedor...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                          )
                        : null,
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(height: 8),

              // Chips de Filtro
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Row(
                  children: [
                    _buildFilterChip('Todas', FiltroCompra.todas),
                    const SizedBox(width: 8),
                    _buildFilterChip('Em Aberto', FiltroCompra.abertas),
                    const SizedBox(width: 8),
                    _buildFilterChip('Pagas', FiltroCompra.pagas),
                    const SizedBox(width: 8),
                    _buildFilterChip('Recebidas', FiltroCompra.recebidas),
                    const SizedBox(width: 8),
                    _buildFilterChip('Atrasadas', FiltroCompra.atrasadas),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // Lista de Compras
              Expanded(
                child: comprasFiltradas.isEmpty
                    ? Center(
                        child: Text(
                          'Nenhuma compra ou nota fiscal encontrada.',
                          style: TextStyle(
                            color: sigo.inkSecondary,
                            fontSize: 16,
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16.0),
                        itemCount: comprasFiltradas.length,
                        itemBuilder: (ctx, idx) {
                          final compra = comprasFiltradas[idx];
                          return _buildCompraCard(compra, sigo);
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMetricCard(
    String title,
    String value,
    Color backgroundColor,
    Color foregroundColor,
    SigoThemeExtension sigo,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: foregroundColor.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: sigo.inkSecondary,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: foregroundColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, FiltroCompra filtro) {
    final isSelected = _filtroSelecionado == filtro;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => setState(() => _filtroSelecionado = filtro),
    );
  }

  Widget _buildCompraCard(CompraNf compra, SigoThemeExtension sigo) {
    final (statusBg, statusInk) = switch (compra.status) {
      StatusCompra.pago => (sigo.lotOnTimeBg, sigo.lotOnTimeInk),
      StatusCompra.parcial => (sigo.lotCompleteBg, sigo.lotCompleteInk),
      StatusCompra.aberto => (sigo.lotPausedBg, sigo.lotPausedInk),
      StatusCompra.cancelado => (sigo.lotDelayedBg, sigo.lotDelayedInk),
    };

    final (recBg, recInk) = switch (compra.statusRecebimento) {
      StatusRecebimentoCompra.recebido => (sigo.lotOnTimeBg, sigo.lotOnTimeInk),
      StatusRecebimentoCompra.parcial => (sigo.lotPausedBg, sigo.lotPausedInk),
      StatusRecebimentoCompra.pendente => (
        sigo.surfaceElevated,
        sigo.inkSecondary,
      ),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Card(
        elevation: 0,
        color: sigo.surfaceRaised,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: sigo.borderHairline),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            context.push(
              '/construtoras/${widget.construtoraId}/obra/${widget.obraId}/compras/${compra.id}',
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
                      child: Row(
                        children: [
                          Icon(Icons.receipt_long, color: sigo.inkSecondary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'NF ${compra.numeroNf} ${compra.serieNf != null ? "(Série ${compra.serieNf})" : ""}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: sigo.inkPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _buildBadge(compra.status.label, statusBg, statusInk),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  compra.fornecedorNome,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: sigo.inkSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${compra.itens.length} ite${compra.itens.length > 1 ? "ns" : "m"} | ${compra.parcelas.length} parcela${compra.parcelas.length > 1 ? "s" : ""}',
                      style: TextStyle(
                        fontSize: 12,
                        color: sigo.inkSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    _buildBadge(compra.statusRecebimento.label, recBg, recInk),
                  ],
                ),
                const Divider(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Emissão: ${compra.dataEmissao.day.toString().padLeft(2, '0')}/${compra.dataEmissao.month.toString().padLeft(2, '0')}/${compra.dataEmissao.year}',
                          style: TextStyle(
                            fontSize: 12,
                            color: sigo.inkSecondary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        if (compra.dataRecebimento != null)
                          Text(
                            'Recebido: ${compra.dataRecebimento!.day.toString().padLeft(2, '0')}/${compra.dataRecebimento!.month.toString().padLeft(2, '0')}/${compra.dataRecebimento!.year}',
                            style: TextStyle(
                              fontSize: 12,
                              color: sigo.lotOnTimeInk,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'R\$ ${compra.totalCompra.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: sigo.lotCompleteInk,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        if (compra.saldoDevedorCents > 0 &&
                            compra.status != StatusCompra.cancelado)
                          Text(
                            'Saldo: R\$ ${compra.saldoDevedor.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontSize: 12,
                              color: sigo.danger,
                              fontWeight: FontWeight.w500,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBadge(
    String label,
    Color backgroundColor,
    Color foregroundColor,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: foregroundColor.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foregroundColor,
          fontWeight: FontWeight.bold,
          fontSize: 11,
        ),
      ),
    );
  }
}
