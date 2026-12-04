import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../common_widgets/sigo_layout.dart';
import '../../../design_system/sigo_theme.dart';
import '../../authentication/data/auth_repository.dart';
import '../data/compras_repository.dart';
import '../domain/compra_nf.dart';
import '../domain/parcela_compra.dart';
import 'widgets/liquidar_parcela_dialog.dart';
import 'widgets/receber_materiais_dialog.dart';

class CompraDetalhesScreen extends ConsumerStatefulWidget {
  final String construtoraId;
  final String obraId;
  final String compraId;

  const CompraDetalhesScreen({
    super.key,
    required this.construtoraId,
    required this.obraId,
    required this.compraId,
  });

  @override
  ConsumerState<CompraDetalhesScreen> createState() =>
      _CompraDetalhesScreenState();
}

class _CompraDetalhesScreenState extends ConsumerState<CompraDetalhesScreen> {
  bool _isLoading = false;

  Future<void> _liquidarParcela(CompraNf compra, ParcelaCompra parcela) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => LiquidarParcelaDialog(
        parcela: parcela,
        fornecedorNome: compra.fornecedorNome,
      ),
    );

    if (result != null && mounted) {
      setState(() => _isLoading = true);
      try {
        final user = ref.read(authRepositoryProvider).currentUser;
        final uid = user?.uid ?? 'anon_user';

        await ref
            .read(comprasRepositoryProvider)
            .liquidarParcela(
              construtoraId: widget.construtoraId,
              obraId: widget.obraId,
              compraId: widget.compraId,
              numeroParcela: parcela.numero,
              pagoPorUid: uid,
              metodoPagamento:
                  result['metodoPagamento'] as MetodoPagamentoCompra,
              dataPagamento: result['dataPagamento'] as DateTime?,
              observacaoPagamento: result['observacao'] as String?,
            );

        if (mounted) {
          final sigo = context.sigoTheme;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Parcela ${parcela.numero} liquidada com sucesso!',
                style: TextStyle(color: sigo.lotOnTimeInk),
              ),
              backgroundColor: sigo.isDark
                  ? sigo.surfaceElevated
                  : sigo.lotOnTimeBg,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          final sigo = context.sigoTheme;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Erro ao liquidar parcela: $e',
                style: TextStyle(color: sigo.lotDelayedInk),
              ),
              backgroundColor: sigo.isDark
                  ? sigo.surfaceElevated
                  : sigo.lotDelayedBg,
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _receberMateriais(CompraNf compra) async {
    final result = await showDialog<Map<String, double>>(
      context: context,
      builder: (ctx) => ReceberMateriaisDialog(compra: compra),
    );

    if (result != null && result.isNotEmpty && mounted) {
      setState(() => _isLoading = true);
      try {
        final user = ref.read(authRepositoryProvider).currentUser;
        final uid = user?.uid ?? 'anon_user';

        await ref
            .read(comprasRepositoryProvider)
            .receberItensNoEstoque(
              construtoraId: widget.construtoraId,
              obraId: widget.obraId,
              compraId: widget.compraId,
              quantidadesRecebidasPorItem: result,
              responsavelId: uid,
            );

        if (mounted) {
          final sigo = context.sigoTheme;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Entrada de materiais realizada no Almoxarifado!',
                style: TextStyle(color: sigo.lotCompleteInk),
              ),
              backgroundColor: sigo.isDark
                  ? sigo.surfaceElevated
                  : sigo.lotCompleteBg,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          final sigo = context.sigoTheme;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Erro ao receber materiais: $e',
                style: TextStyle(color: sigo.lotDelayedInk),
              ),
              backgroundColor: sigo.isDark
                  ? sigo.surfaceElevated
                  : sigo.lotDelayedBg,
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _cancelarCompra(CompraNf compra) async {
    final controller = TextEditingController();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final dialogSigo = ctx.sigoTheme;
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: dialogSigo.lotPausedInk),
              const SizedBox(width: 8),
              const Text('Cancelar Compra'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Esta ação cancelará a compra e todas as suas parcelas em aberto. É obrigatório registrar uma justificativa formal.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Motivo do Cancelamento *',
                  hintText: 'Mínimo de 10 caracteres...',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Voltar'),
            ),
            FilledButton(
              onPressed: () {
                if (controller.text.trim().length >= 10) {
                  Navigator.of(ctx).pop(true);
                } else {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'O motivo deve conter ao menos 10 caracteres.',
                      ),
                    ),
                  );
                }
              },
              style: FilledButton.styleFrom(
                backgroundColor: dialogSigo.danger,
                foregroundColor: dialogSigo.onAccent,
              ),
              child: const Text('Confirmar Cancelamento'),
            ),
          ],
        );
      },
    );

    if (confirm == true && mounted) {
      setState(() => _isLoading = true);
      try {
        final user = ref.read(authRepositoryProvider).currentUser;
        final uid = user?.uid ?? 'anon_user';

        await ref
            .read(comprasRepositoryProvider)
            .cancelarCompra(
              construtoraId: widget.construtoraId,
              obraId: widget.obraId,
              compraId: widget.compraId,
              canceladoPorUid: uid,
              motivoCancelamento: controller.text.trim(),
            );

        if (mounted) {
          final sigo = context.sigoTheme;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Compra cancelada com sucesso.',
                style: TextStyle(color: sigo.lotPausedInk),
              ),
              backgroundColor: sigo.isDark
                  ? sigo.surfaceElevated
                  : sigo.lotPausedBg,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          final sigo = context.sigoTheme;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Erro ao cancelar: $e',
                style: TextStyle(color: sigo.lotDelayedInk),
              ),
              backgroundColor: sigo.isDark
                  ? sigo.surfaceElevated
                  : sigo.lotDelayedBg,
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final sigo = context.sigoTheme;
    final compraAsync = ref.watch(
      compraDetailsFutureProvider((
        construtoraId: widget.construtoraId,
        obraId: widget.obraId,
        compraId: widget.compraId,
      )),
    );

    return SigoLayout(
      title: 'Detalhes da Compra / NF',
      activeRoute:
          '/construtoras/${widget.construtoraId}/obra/${widget.obraId}/compras',
      actions: [
        compraAsync.maybeWhen(
          data: (compra) {
            if (compra == null) return const SizedBox.shrink();
            final podeCancelar =
                compra.status != StatusCompra.cancelado &&
                !compra.parcelas.any(
                  (p) => p.status == StatusParcelaCompra.pago,
                );

            return PopupMenuButton<String>(
              onSelected: (val) {
                if (val == 'editar') {
                  context.push(
                    '/construtoras/${widget.construtoraId}/obra/${widget.obraId}/compras/${widget.compraId}/editar',
                  );
                } else if (val == 'cancelar') {
                  _cancelarCompra(compra);
                }
              },
              itemBuilder: (ctx) => [
                if (compra.status != StatusCompra.pago &&
                    compra.status != StatusCompra.cancelado)
                  const PopupMenuItem(
                    value: 'editar',
                    child: Row(
                      children: [
                        Icon(Icons.edit, size: 20),
                        SizedBox(width: 8),
                        Text('Editar Compra'),
                      ],
                    ),
                  ),
                if (podeCancelar)
                  PopupMenuItem(
                    value: 'cancelar',
                    child: Row(
                      children: [
                        Icon(Icons.cancel, size: 20, color: sigo.danger),
                        const SizedBox(width: 8),
                        Text(
                          'Cancelar Compra',
                          style: TextStyle(color: sigo.danger),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
          orElse: () => const SizedBox.shrink(),
        ),
      ],
      child: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : compraAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) =>
                  Center(child: Text('Erro ao carregar detalhes: $err')),
              data: (compra) {
                if (compra == null) {
                  return const Center(child: Text('Compra não encontrada.'));
                }

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Cabeçalho Principal
                      _buildHeaderCard(compra, sigo),
                      const SizedBox(height: 16),

                      // Resumo Financeiro
                      _buildFinanceCard(compra, sigo),
                      const SizedBox(height: 16),

                      // Seção de Itens da Compra
                      _buildItensSection(compra, sigo),
                      const SizedBox(height: 16),

                      // Seção de Parcelas
                      _buildParcelasSection(compra, sigo),

                      // Informações de Cancelamento
                      if (compra.status == StatusCompra.cancelado) ...[
                        const SizedBox(height: 16),
                        _buildCancelamentoCard(compra, sigo),
                      ],
                    ],
                  ),
                );
              },
            ),
    );
  }

  Widget _buildHeaderCard(CompraNf compra, SigoThemeExtension sigo) {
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

    return _buildCard(
      sigo: sigo,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nota Fiscal: ${compra.numeroNf} ${compra.serieNf != null ? "Série ${compra.serieNf}" : ""}',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: sigo.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      compra.fornecedorNome,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: sigo.inkSecondary,
                      ),
                    ),
                    if (compra.fornecedorDocumento != null &&
                        compra.fornecedorDocumento!.isNotEmpty)
                      Text(
                        'CNPJ/CPF: ${compra.fornecedorDocumento}',
                        style: TextStyle(
                          fontSize: 13,
                          color: sigo.inkSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _buildBadge(
                    label: compra.status.label,
                    backgroundColor: statusBg,
                    foregroundColor: statusInk,
                  ),
                  const SizedBox(height: 6),
                  _buildBadge(
                    label: compra.statusRecebimento.label,
                    backgroundColor: recBg,
                    foregroundColor: recInk,
                  ),
                  if (compra.isAtrasada) ...[
                    const SizedBox(height: 6),
                    _buildBadge(
                      label: 'Parcela em Atraso',
                      backgroundColor: sigo.lotDelayedBg,
                      foregroundColor: sigo.lotDelayedInk,
                    ),
                  ],
                ],
              ),
            ],
          ),
          const Divider(height: 24),
          Wrap(
            spacing: 24,
            runSpacing: 8,
            children: [
              _buildInfoColumn(
                'Data de Emissão',
                '${compra.dataEmissao.day.toString().padLeft(2, '0')}/${compra.dataEmissao.month.toString().padLeft(2, '0')}/${compra.dataEmissao.year}',
                sigo,
              ),
              if (compra.dataRecebimento != null)
                _buildInfoColumn(
                  'Data de Recebimento',
                  '${compra.dataRecebimento!.day.toString().padLeft(2, '0')}/${compra.dataRecebimento!.month.toString().padLeft(2, '0')}/${compra.dataRecebimento!.year}',
                  sigo,
                ),
              if (compra.chaveAcessoNf != null &&
                  compra.chaveAcessoNf!.isNotEmpty)
                _buildInfoColumn(
                  'Chave de Acesso',
                  compra.chaveAcessoNf!,
                  sigo,
                ),
            ],
          ),
          if (compra.descricao != null && compra.descricao!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Descrição: ${compra.descricao}',
              style: TextStyle(fontSize: 13, color: sigo.inkSecondary),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFinanceCard(CompraNf compra, SigoThemeExtension sigo) {
    return _buildCard(
      sigo: sigo,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Composição Financeira da Compra',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: sigo.inkPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildFinanceTile(
                  'Valor dos Itens',
                  'R\$ ${compra.valorItens.toStringAsFixed(2)}',
                  sigo.inkPrimary,
                  sigo,
                ),
              ),
              Expanded(
                child: _buildFinanceTile(
                  'Frete / Despesas',
                  'R\$ ${(compra.frete + compra.despesasAcessorias).toStringAsFixed(2)}',
                  sigo.inkPrimary,
                  sigo,
                ),
              ),
              Expanded(
                child: _buildFinanceTile(
                  'Desconto',
                  'R\$ ${compra.desconto.toStringAsFixed(2)}',
                  sigo.lotPausedInk,
                  sigo,
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          Row(
            children: [
              Expanded(
                child: _buildFinanceTile(
                  'Total da Compra',
                  'R\$ ${compra.totalCompra.toStringAsFixed(2)}',
                  sigo.lotCompleteInk,
                  sigo,
                  isBold: true,
                ),
              ),
              Expanded(
                child: _buildFinanceTile(
                  'Total Pago',
                  'R\$ ${compra.totalPago.toStringAsFixed(2)}',
                  sigo.lotOnTimeInk,
                  sigo,
                  isBold: true,
                ),
              ),
              Expanded(
                child: _buildFinanceTile(
                  'Saldo Devedor',
                  'R\$ ${compra.saldoDevedor.toStringAsFixed(2)}',
                  compra.saldoDevedorCents > 0
                      ? sigo.danger
                      : sigo.lotOnTimeInk,
                  sigo,
                  isBold: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildItensSection(CompraNf compra, SigoThemeExtension sigo) {
    final temPendente =
        !compra.isTotalmenteRecebido && compra.status != StatusCompra.cancelado;

    return _buildCard(
      sigo: sigo,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Itens Faturados (${compra.itens.length})',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: sigo.inkPrimary,
                ),
              ),
              if (temPendente)
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: sigo.actionBlue,
                    foregroundColor: sigo.onAccent,
                  ),
                  onPressed: () => _receberMateriais(compra),
                  icon: const Icon(Icons.inventory_2, size: 18),
                  label: const Text('Receber no Estoque'),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (compra.itens.isEmpty)
            Text(
              'Nenhum item discriminado nesta compra.',
              style: TextStyle(color: sigo.inkSecondary),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: compra.itens.length,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (ctx, idx) {
                final item = compra.itens[idx];
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    CircleAvatar(
                      backgroundColor: item.isTotalmenteRecebido
                          ? sigo.lotOnTimeBg
                          : sigo.lotCompleteBg,
                      child: Icon(
                        item.isTotalmenteRecebido
                            ? Icons.check
                            : Icons.category,
                        color: item.isTotalmenteRecebido
                            ? sigo.lotOnTimeInk
                            : sigo.lotCompleteInk,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.materialNome,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: sigo.inkPrimary,
                            ),
                          ),
                          Text(
                            'Quantidade: ${item.quantidade} ${item.unidadeMedida} × R\$ ${item.valorUnitario.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontSize: 13,
                              color: sigo.inkSecondary,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          Text(
                            'Recebido: ${item.quantidadeRecebida} ${item.unidadeMedida} ${item.quantidadePendente > 0 ? "(Pendente: ${item.quantidadePendente})" : ""}',
                            style: TextStyle(
                              fontSize: 12,
                              color: item.isTotalmenteRecebido
                                  ? sigo.lotOnTimeInk
                                  : sigo.lotPausedInk,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      'R\$ ${item.valorTotal.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: sigo.inkPrimary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildParcelasSection(CompraNf compra, SigoThemeExtension sigo) {
    return _buildCard(
      sigo: sigo,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Parcelas e Vencimentos (${compra.parcelas.length})',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: sigo.inkPrimary,
                ),
              ),
              if (compra.isQuitada)
                _buildBadge(
                  label: 'Totalmente Quitado',
                  backgroundColor: sigo.lotOnTimeBg,
                  foregroundColor: sigo.lotOnTimeInk,
                ),
            ],
          ),
          const SizedBox(height: 12),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: compra.parcelas.length,
            separatorBuilder: (_, _) => const Divider(),
            itemBuilder: (ctx, idx) {
              final parcela = compra.parcelas[idx];
              final isPaga = parcela.status == StatusParcelaCompra.pago;

              return Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isPaga ? sigo.lotOnTimeBg : sigo.lotPausedBg,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${parcela.numero}ª',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isPaga ? sigo.lotOnTimeInk : sigo.lotPausedInk,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'R\$ ${parcela.valor.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: sigo.inkPrimary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text(
                          'Vencimento: ${parcela.dataVencimento.day.toString().padLeft(2, '0')}/${parcela.dataVencimento.month.toString().padLeft(2, '0')}/${parcela.dataVencimento.year}',
                          style: TextStyle(
                            fontSize: 12,
                            color: sigo.inkSecondary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        if (isPaga && parcela.dataPagamento != null)
                          Text(
                            'Pago em: ${parcela.dataPagamento!.day.toString().padLeft(2, '0')}/${parcela.dataPagamento!.month.toString().padLeft(2, '0')}/${parcela.dataPagamento!.year} via ${parcela.metodoPagamento?.label ?? "Outro"}',
                            style: TextStyle(
                              fontSize: 11,
                              color: sigo.lotOnTimeInk,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (!isPaga && compra.status != StatusCompra.cancelado)
                    FilledButton.tonal(
                      onPressed: () => _liquidarParcela(compra, parcela),
                      child: const Text('Liquidar'),
                    )
                  else
                    _buildBadge(
                      label: parcela.status.label,
                      backgroundColor: isPaga
                          ? sigo.lotOnTimeBg
                          : sigo.surfaceElevated,
                      foregroundColor: isPaga
                          ? sigo.lotOnTimeInk
                          : sigo.inkSecondary,
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCancelamentoCard(CompraNf compra, SigoThemeExtension sigo) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: sigo.lotDelayedBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: sigo.lotDelayedInk.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline, color: sigo.lotDelayedInk),
              const SizedBox(width: 8),
              Text(
                'Compra Cancelada',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: sigo.lotDelayedInk,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Motivo: ${compra.motivoCancelamento ?? "Não informado"}',
            style: TextStyle(color: sigo.inkPrimary),
          ),
          if (compra.dataCancelamento != null)
            Text(
              'Data: ${compra.dataCancelamento!.day}/${compra.dataCancelamento!.month}/${compra.dataCancelamento!.year}',
              style: TextStyle(fontSize: 12, color: sigo.inkSecondary),
            ),
        ],
      ),
    );
  }

  Widget _buildInfoColumn(
    String label,
    String value,
    SigoThemeExtension sigo,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: sigo.inkSecondary)),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: sigo.inkPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildFinanceTile(
    String label,
    String value,
    Color color,
    SigoThemeExtension sigo, {
    bool isBold = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: sigo.inkSecondary)),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: isBold ? 16 : 14,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  Widget _buildCard({required SigoThemeExtension sigo, required Widget child}) {
    return Card(
      elevation: 0,
      color: sigo.surfaceRaised,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: sigo.borderHairline),
      ),
      child: Padding(padding: const EdgeInsets.all(16.0), child: child),
    );
  }

  Widget _buildBadge({
    required String label,
    required Color backgroundColor,
    required Color foregroundColor,
  }) {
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
