import 'package:flutter/material.dart';

import '../../../../core/contracts.dart';
import '../../../../design_system/sigo_theme.dart';

class RetificacaoChamadaDialog extends StatefulWidget {
  final int totalCostCentsAnterior;
  final int totalCostCentsNovo;

  const RetificacaoChamadaDialog({
    super.key,
    required this.totalCostCentsAnterior,
    required this.totalCostCentsNovo,
  });

  @override
  State<RetificacaoChamadaDialog> createState() =>
      _RetificacaoChamadaDialogState();
}

class _RetificacaoChamadaDialogState extends State<RetificacaoChamadaDialog> {
  final _motivoController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _motivoController.dispose();
    super.dispose();
  }

  bool get _isMotivoValido => _motivoController.text.trim().length >= 10;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sigo = context.sigoTheme;
    final diffCents = widget.totalCostCentsNovo - widget.totalCostCentsAnterior;
    final diffFormatted =
        '${diffCents >= 0 ? '+' : ''}${formatCents(diffCents)}';

    return AlertDialog(
      backgroundColor: sigo.surfaceRaised,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: sigo.borderHairline),
      ),
      title: Row(
        children: [
          Icon(Icons.history_edu, color: sigo.actionBlue),
          const SizedBox(width: 8),
          const Text('Retificação de Chamada'),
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
                'Esta chamada já se encontra encerrada no sistema. Qualquer alteração exigirá justificativa formal para a trilha de auditoria contábil.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              // Comparativo de custos
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: sigo.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: sigo.borderHairline),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Custo Anterior:'),
                        Text(
                          formatCents(widget.totalCostCentsAnterior),
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Novo Custo:'),
                        Text(
                          formatCents(widget.totalCostCentsNovo),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: sigo.actionBlue,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Diferença (Δ):'),
                        Text(
                          diffFormatted,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: diffCents > 0
                                ? sigo.lotPausedInk
                                : (diffCents < 0
                                      ? sigo.lotOnTimeInk
                                      : sigo.inkDisabled),
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _motivoController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Motivo da Retificação *',
                  hintText: 'Ex.: Correção de apontamento do colaborador X...',
                  border: OutlineInputBorder(),
                  helperText: 'Mínimo de 10 caracteres',
                ),
                onChanged: (_) => setState(() {}),
                validator: (val) {
                  if (val == null || val.trim().length < 10) {
                    return 'Justificativa obrigatória (mínimo 10 caracteres)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 16,
                    color: sigo.danger,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Esta ação será registrada permanentemente na trilha de auditoria contábil.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: sigo.danger,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancelar'),
        ),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: sigo.actionBlue,
            foregroundColor: sigo.onAccent,
          ),
          icon: const Icon(Icons.check),
          label: const Text('Confirmar Retificação'),
          onPressed: _isMotivoValido
              ? () {
                  if (_formKey.currentState?.validate() ?? false) {
                    Navigator.of(context).pop(_motivoController.text.trim());
                  }
                }
              : null,
        ),
      ],
    );
  }
}
