import 'package:flutter/material.dart';

import '../../../../design_system/sigo_theme.dart';
import '../../domain/parcela_compra.dart';

class LiquidarParcelaDialog extends StatefulWidget {
  final ParcelaCompra parcela;
  final String fornecedorNome;

  const LiquidarParcelaDialog({
    super.key,
    required this.parcela,
    required this.fornecedorNome,
  });

  @override
  State<LiquidarParcelaDialog> createState() => _LiquidarParcelaDialogState();
}

class _LiquidarParcelaDialogState extends State<LiquidarParcelaDialog> {
  final _formKey = GlobalKey<FormState>();
  late DateTime _dataPagamento;
  MetodoPagamentoCompra _metodoPagamento = MetodoPagamentoCompra.pix;
  final _obsController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _dataPagamento = DateTime.now();
  }

  @override
  void dispose() {
    _obsController.dispose();
    super.dispose();
  }

  Future<void> _selecionarData() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dataPagamento,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _dataPagamento = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sigo = context.sigoTheme;
    return AlertDialog(
      backgroundColor: sigo.surfaceRaised,
      title: Row(
        children: [
          Icon(Icons.check_circle_outline, color: sigo.lotOnTimeInk),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Liquidar Parcela ${widget.parcela.numero}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: sigo.inkPrimary,
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Fornecedor: ${widget.fornecedorNome}',
                style: TextStyle(
                  color: sigo.inkSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: sigo.lotOnTimeBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: sigo.lotOnTimeInk.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Valor a Pagar:',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: sigo.inkPrimary,
                      ),
                    ),
                    Text(
                      'R\$ ${widget.parcela.valor.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: sigo.lotOnTimeInk,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Data do Pagamento
              InkWell(
                onTap: _selecionarData,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Data do Pagamento *',
                    border: OutlineInputBorder(),
                    suffixIcon: Icon(Icons.calendar_today),
                  ),
                  child: Text(
                    '${_dataPagamento.day.toString().padLeft(2, '0')}/${_dataPagamento.month.toString().padLeft(2, '0')}/${_dataPagamento.year}',
                    style: const TextStyle(
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Método de Pagamento
              DropdownButtonFormField<MetodoPagamentoCompra>(
                initialValue: _metodoPagamento,
                decoration: const InputDecoration(
                  labelText: 'Forma de Pagamento *',
                  border: OutlineInputBorder(),
                ),
                items: MetodoPagamentoCompra.values.map((m) {
                  return DropdownMenuItem(value: m, child: Text(m.label));
                }).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _metodoPagamento = val);
                },
              ),
              const SizedBox(height: 16),
              // Observações
              TextFormField(
                controller: _obsController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Observação / Referência do Pagamento',
                  hintText: 'Ex.: Chave Pix CNPJ, comprovante nº 9876...',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton.icon(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.of(context).pop({
                'dataPagamento': _dataPagamento,
                'metodoPagamento': _metodoPagamento,
                'observacao': _obsController.text.trim().isEmpty
                    ? null
                    : _obsController.text.trim(),
              });
            }
          },
          icon: const Icon(Icons.check),
          label: const Text('Confirmar Liquidação'),
          style: FilledButton.styleFrom(
            backgroundColor: sigo.actionBlue,
            foregroundColor: sigo.onAccent,
          ),
        ),
      ],
    );
  }
}
