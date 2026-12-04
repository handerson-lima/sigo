import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../design_system/sigo_theme.dart';
import '../../application/investidor_providers.dart';
import '../../domain/investidor_models.dart';
import '../utils/decimal_parser.dart';

/// Diálogo administrativo para renovação atômica de um aporte financeiro.
///
/// Pré-preenche valor, taxa, prazo e data de início com base no [aporte]
/// anterior, exibindo a simulação automática de rentabilidade em tempo real.
class RenovarAporteDialog extends ConsumerStatefulWidget {
  final Aporte aporte;

  const RenovarAporteDialog({
    super.key,
    required this.aporte,
  });

  /// Abre o diálogo de renovação de aporte e retorna `true` se confirmado.
  static Future<bool?> show(
    BuildContext context, {
    required Aporte aporte,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => RenovarAporteDialog(aporte: aporte),
    );
  }

  @override
  ConsumerState<RenovarAporteDialog> createState() =>
      _RenovarAporteDialogState();
}

class _RenovarAporteDialogState extends ConsumerState<RenovarAporteDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _valorController;
  late final TextEditingController _taxaController;
  late final TextEditingController _prazoController;

  final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: r'R$',
  );
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');

  late DateTime _dataInicio;
  String? _submitError;
  bool _isSubmitting = false;

  static DateTime _initialStartDate(Aporte aporte) {
    final now = DateTime.now();
    final hoje = DateTime(now.year, now.month, now.day);
    final venc = aporte.dataVencimento;
    final diaSeguinteVencimento = DateTime(
      venc.year,
      venc.month,
      venc.day,
    ).add(const Duration(days: 1));
    return diaSeguinteVencimento.isAfter(hoje) ? diaSeguinteVencimento : hoje;
  }

  @override
  void initState() {
    super.initState();
    _valorController = TextEditingController(
      text: widget.aporte.valorAportado.toStringAsFixed(2).replaceAll('.', ','),
    );
    _taxaController = TextEditingController(
      text: widget.aporte.taxaRetornoPercentual
          .toStringAsFixed(2)
          .replaceAll('.', ','),
    );
    _prazoController = TextEditingController(
      text: widget.aporte.prazoMeses.toString(),
    );
    _dataInicio = _initialStartDate(widget.aporte);

    _valorController.addListener(_onCalculoInputsChanged);
    _taxaController.addListener(_onCalculoInputsChanged);
    _prazoController.addListener(_onCalculoInputsChanged);
  }

  @override
  void dispose() {
    _valorController.removeListener(_onCalculoInputsChanged);
    _taxaController.removeListener(_onCalculoInputsChanged);
    _prazoController.removeListener(_onCalculoInputsChanged);
    _valorController.dispose();
    _taxaController.dispose();
    _prazoController.dispose();
    super.dispose();
  }

  void _onCalculoInputsChanged() {
    if (mounted) setState(() {});
  }

  int? _parsePrazoMeses(String raw) {
    final cleaned = raw.trim();
    if (cleaned.isEmpty) return null;
    return int.tryParse(cleaned);
  }

  ({double lucro, double total, DateTime vencimento})? _calcularPreview() {
    final valor = parseDecimalPtBr(_valorController.text);
    final taxa = parseDecimalPtBr(_taxaController.text);
    final prazo = _parsePrazoMeses(_prazoController.text);

    if (valor == null || valor < 0.01 || valor > 1000000000) return null;
    if (taxa == null || taxa < 0 || taxa > 1000) return null;
    if (prazo == null || prazo < 1 || prazo > 600) return null;

    final lucro = Aporte.calcularLucroEstimado(valor, taxa);
    final total = Aporte.calcularValorTotalReceber(valor, lucro);
    final vencimento = Aporte.calcularDataVencimento(_dataInicio, prazo);

    return (lucro: lucro, total: total, vencimento: vencimento);
  }

  Future<void> _selecionarDataInicio() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dataInicio,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() {
        _dataInicio = DateTime(picked.year, picked.month, picked.day);
      });
    }
  }

  Future<void> _confirmarRenovacao() async {
    setState(() {
      _submitError = null;
    });

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final valor = parseDecimalPtBr(_valorController.text)!;
    final taxa = parseDecimalPtBr(_taxaController.text)!;
    final prazo = _parsePrazoMeses(_prazoController.text)!;

    setState(() {
      _isSubmitting = true;
    });

    try {
      final ok = await ref
          .read(investidorActionControllerProvider.notifier)
          .renovarAporte(
            aporteAnteriorId: widget.aporte.id,
            novoValorAportado: valor,
            novaTaxaRetornoPercentual: taxa,
            novaDataInicio: _dataInicio,
            novoPrazoMeses: prazo,
          );

      if (!ok) {
        final actionState = ref.read(investidorActionControllerProvider);
        throw actionState.error ??
            StateError('Não foi possível renovar o aporte.');
      }

      if (!mounted) return;
      final messenger = ScaffoldMessenger.maybeOf(context);
      Navigator.of(context).pop(true);
      messenger?.showSnackBar(
        const SnackBar(content: Text('Aporte renovado com sucesso.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _submitError = 'Erro ao renovar aporte: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sigo = context.sigoTheme;
    final calculo = _calcularPreview();
    final aporte = widget.aporte;

    final valorField = TextFormField(
      key: const ValueKey('renovar_aporte_valor_field'),
      controller: _valorController,
      enabled: !_isSubmitting,
      style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
      keyboardType: const TextInputType.numberWithOptions(
        decimal: true,
      ),
      decoration: const InputDecoration(
        labelText: r'Valor Aportado (R$)',
        border: OutlineInputBorder(),
      ),
      validator: (value) {
        final parsed = parseDecimalPtBr(value ?? '');
        if (parsed == null || parsed < 0.01 || parsed > 1000000000) {
          return 'Informe um valor entre 0,01 e 1.000.000.000.';
        }
        return null;
      },
    );

    final taxaField = TextFormField(
      key: const ValueKey('renovar_aporte_taxa_field'),
      controller: _taxaController,
      enabled: !_isSubmitting,
      style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
      keyboardType: const TextInputType.numberWithOptions(
        decimal: true,
      ),
      decoration: const InputDecoration(
        labelText: 'Taxa de Retorno (%)',
        border: OutlineInputBorder(),
      ),
      validator: (value) {
        final parsed = parseDecimalPtBr(value ?? '');
        if (parsed == null || parsed < 0 || parsed > 1000) {
          return 'Informe uma taxa entre 0% e 1.000%.';
        }
        return null;
      },
    );

    final dataInicioField = InkWell(
      key: const ValueKey('renovar_aporte_data_inicio_button'),
      onTap: _isSubmitting ? null : _selecionarDataInicio,
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Nova Data de Início',
          border: OutlineInputBorder(),
          suffixIcon: Icon(Icons.calendar_today),
        ),
        child: Text(
          _dateFormat.format(_dataInicio),
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
        ),
      ),
    );

    final prazoField = TextFormField(
      key: const ValueKey('renovar_aporte_prazo_field'),
      controller: _prazoController,
      enabled: !_isSubmitting,
      style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
      keyboardType: TextInputType.number,
      decoration: const InputDecoration(
        labelText: 'Prazo (meses)',
        border: OutlineInputBorder(),
      ),
      validator: (value) {
        final parsed = _parsePrazoMeses(value ?? '');
        if (parsed == null || parsed < 1 || parsed > 600) {
          return 'Informe um prazo entre 1 e 600 meses.';
        }
        return null;
      },
    );

    return AlertDialog(
      backgroundColor: sigo.surfaceRaised,
      title: const Text('Renovar Aporte'),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  margin: EdgeInsets.zero,
                  elevation: 0,
                  color: sigo.surfaceElevated,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: sigo.borderHairline),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${aporte.investidorNome} • Lote ${aporte.loteIdentificacao}',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: sigo.inkPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Vencimento atual: ${_dateFormat.format(aporte.dataVencimento)} • '
                          'Total atual: ${_currencyFormat.format(aporte.valorTotalReceber)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: sigo.inkSecondary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth < 380) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          valorField,
                          const SizedBox(height: 12),
                          taxaField,
                          const SizedBox(height: 12),
                          dataInicioField,
                          const SizedBox(height: 12),
                          prazoField,
                        ],
                      );
                    }
                    return Column(
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: valorField),
                            const SizedBox(width: 12),
                            Expanded(child: taxaField),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: dataInicioField),
                            const SizedBox(width: 12),
                            Expanded(child: prazoField),
                          ],
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                Card(
                  key: const ValueKey('renovar_aporte_calculo_card'),
                  color: sigo.surfaceElevated,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: sigo.borderHairline),
                  ),
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Simulação Automática',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: sigo.inkPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _RenovacaoCalculoLinha(
                          label: 'Lucro Estimado',
                          value: calculo != null
                              ? _currencyFormat.format(calculo.lucro)
                              : '--',
                        ),
                        const SizedBox(height: 4),
                        _RenovacaoCalculoLinha(
                          label: 'Valor Total a Receber',
                          value: calculo != null
                              ? _currencyFormat.format(calculo.total)
                              : '--',
                          highlight: true,
                        ),
                        const SizedBox(height: 4),
                        _RenovacaoCalculoLinha(
                          label: 'Data de Vencimento',
                          value: calculo != null
                              ? _dateFormat.format(calculo.vencimento)
                              : '--',
                        ),
                      ],
                    ),
                  ),
                ),
                if (_submitError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _submitError!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: sigo.danger,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting
              ? null
              : () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: const ValueKey('renovar_aporte_confirmar_button'),
          onPressed: _isSubmitting ? null : _confirmarRenovacao,
          style: FilledButton.styleFrom(
            backgroundColor: sigo.actionBlue,
            foregroundColor: sigo.onAccent,
          ),
          child: _isSubmitting
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: sigo.onAccent,
                  ),
                )
              : const Text('Confirmar Renovação'),
        ),
      ],
    );
  }
}

class _RenovacaoCalculoLinha extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _RenovacaoCalculoLinha({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sigo = context.sigoTheme;
    final valueStyle = theme.textTheme.bodyMedium?.copyWith(
      fontWeight: highlight ? FontWeight.bold : FontWeight.w600,
      color: highlight ? sigo.actionBlue : sigo.inkPrimary,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 240) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.bodyMedium,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                value,
                style: valueStyle,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          );
        }
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.bodyMedium,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.end,
                overflow: TextOverflow.ellipsis,
                style: valueStyle,
              ),
            ),
          ],
        );
      },
    );
  }
}
