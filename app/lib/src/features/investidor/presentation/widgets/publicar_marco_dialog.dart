import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../design_system/sigo_theme.dart';
import '../../../authentication/data/auth_repository.dart';
import '../../../lotes/domain/lote.dart';
import '../../application/investidor_providers.dart';

/// Diálogo administrativo para publicação de marcos de andamento em um lote.
class PublicarMarcoDialog extends ConsumerStatefulWidget {
  final String construtoraId;
  final List<Lote>? lotesOverride;
  final FirebaseFirestore? firestore;

  const PublicarMarcoDialog({
    super.key,
    required this.construtoraId,
    this.lotesOverride,
    this.firestore,
  });

  /// Abre o diálogo de publicação de marco e retorna `true` se publicado.
  static Future<bool?> show(
    BuildContext context, {
    required String construtoraId,
    List<Lote>? lotesOverride,
    FirebaseFirestore? firestore,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => PublicarMarcoDialog(
        construtoraId: construtoraId,
        lotesOverride: lotesOverride,
        firestore: firestore,
      ),
    );
  }

  @override
  ConsumerState<PublicarMarcoDialog> createState() =>
      _PublicarMarcoDialogState();
}

class _PublicarMarcoDialogState extends ConsumerState<PublicarMarcoDialog> {
  static const List<({String value, String label})> _categorias = [
    (value: 'obra', label: 'Obra'),
    (value: 'burocratico', label: 'Burocrático'),
    (value: 'comercial', label: 'Comercial'),
  ];

  final _formKey = GlobalKey<FormState>();
  final _tituloController = TextEditingController();
  final _descricaoController = TextEditingController();
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');

  String? _selectedLoteId;
  String _categoria = 'obra';
  DateTime _dataEvento = _todayDateOnly();
  bool _visivelInvestidor = true;

  List<Lote> _lotes = const [];
  bool _loadingLotes = false;
  String? _lotesError;
  String? _submitError;
  bool _isSubmitting = false;

  static DateTime _todayDateOnly() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void initState() {
    super.initState();
    if (widget.lotesOverride != null) {
      _lotes = List<Lote>.from(widget.lotesOverride!)
        ..sort((a, b) => a.name.compareTo(b.name));
      if (_lotes.length == 1) {
        _selectedLoteId = _lotes.first.id;
      }
    } else {
      _carregarLotes();
    }
  }

  @override
  void dispose() {
    _tituloController.dispose();
    _descricaoController.dispose();
    super.dispose();
  }

  Future<void> _carregarLotes() async {
    setState(() {
      _loadingLotes = true;
      _lotesError = null;
    });

    try {
      final db = widget.firestore ?? FirebaseFirestore.instance;
      final snapshot = await db
          .collection('lotes')
          .where('construtoraId', isEqualTo: widget.construtoraId.trim())
          .get();

      final lotes = snapshot.docs.map((doc) {
        final data = Map<String, dynamic>.from(doc.data());
        data['id'] ??= doc.id;
        return Lote.fromJson(data).copyWith(id: doc.id);
      }).toList()..sort((a, b) => a.name.compareTo(b.name));

      if (!mounted) return;
      setState(() {
        _lotes = lotes;
        _loadingLotes = false;
        if (_selectedLoteId == null && lotes.length == 1) {
          _selectedLoteId = lotes.first.id;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingLotes = false;
        _lotesError = 'Não foi possível carregar os lotes: $e';
      });
    }
  }

  Lote? _findLoteSelecionado() {
    if (_selectedLoteId == null) return null;
    for (final item in _lotes) {
      if (item.id == _selectedLoteId) return item;
    }
    return null;
  }

  Future<void> _selecionarDataEvento() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dataEvento,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() {
        _dataEvento = DateTime(picked.year, picked.month, picked.day);
      });
    }
  }

  Future<void> _publicarMarco() async {
    if (_isSubmitting) return;

    setState(() {
      _submitError = null;
    });

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final lote = _findLoteSelecionado();
    if (lote == null) {
      setState(() {
        _submitError = 'Selecione um lote válido.';
      });
      return;
    }

    final autorId = ref.read(authStateChangesProvider).value?.uid.trim() ?? '';
    if (autorId.isEmpty) {
      final sigo = context.sigoTheme;
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Sessão expirada. Faça login novamente.',
              style: TextStyle(color: sigo.onAccent),
            ),
            backgroundColor: sigo.danger,
          ),
        );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final ok = await ref
          .read(investidorActionControllerProvider.notifier)
          .publicarMarcoLote(
            construtoraId: widget.construtoraId.trim(),
            loteId: lote.id,
            titulo: _tituloController.text.trim(),
            descricao: _descricaoController.text.trim(),
            categoria: _categoria,
            visivelInvestidor: _visivelInvestidor,
            dataEvento: _dataEvento,
            autorId: autorId,
          );

      if (!ok) {
        final actionState = ref.read(investidorActionControllerProvider);
        throw actionState.error ??
            StateError('Não foi possível publicar o marco.');
      }

      if (!mounted) return;
      final messenger = ScaffoldMessenger.maybeOf(context);
      Navigator.of(context).pop(true);
      messenger?.showSnackBar(
        const SnackBar(content: Text('Marco publicado com sucesso.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _submitError = 'Erro ao publicar marco: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(authStateChangesProvider);
    final theme = Theme.of(context);
    final sigo = context.sigoTheme;

    final categoriaField = DropdownButtonFormField<String>(
      key: const ValueKey('publicar_marco_categoria_dropdown'),
      initialValue: _categoria,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Categoria',
        border: OutlineInputBorder(),
      ),
      items: _categorias
          .map(
            (cat) => DropdownMenuItem<String>(
              value: cat.value,
              child: Text(cat.label),
            ),
          )
          .toList(),
      onChanged: _isSubmitting
          ? null
          : (value) {
              if (value != null) {
                setState(() {
                  _categoria = value;
                });
              }
            },
    );

    final dataField = InkWell(
      key: const ValueKey('publicar_marco_data_button'),
      onTap: _isSubmitting ? null : _selecionarDataEvento,
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Data do Evento',
          border: OutlineInputBorder(),
          suffixIcon: Icon(Icons.calendar_today),
        ),
        child: Text(
          _dateFormat.format(_dataEvento),
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
        ),
      ),
    );

    return AlertDialog(
      backgroundColor: sigo.surfaceRaised,
      title: const Text('Publicar Marco'),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_loadingLotes)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: LinearProgressIndicator(),
                  )
                else if (_lotesError != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _lotesError!,
                            style: TextStyle(color: sigo.danger),
                          ),
                        ),
                        TextButton(
                          onPressed: _carregarLotes,
                          child: const Text('Tentar novamente'),
                        ),
                      ],
                    ),
                  ),
                DropdownButtonFormField<String>(
                  key: const ValueKey('publicar_marco_lote_dropdown'),
                  initialValue: _findLoteSelecionado()?.id,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Lote',
                    border: OutlineInputBorder(),
                  ),
                  items: _lotes
                      .map(
                        (lote) => DropdownMenuItem<String>(
                          value: lote.id,
                          child: Text(
                            '${lote.name} — ${lote.loteamentoId}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (_isSubmitting || _loadingLotes)
                      ? null
                      : (value) {
                          setState(() {
                            _selectedLoteId = value;
                          });
                        },
                  validator: (value) => (value == null || value.isEmpty)
                      ? 'Selecione um lote.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('publicar_marco_titulo_field'),
                  controller: _tituloController,
                  enabled: !_isSubmitting,
                  decoration: const InputDecoration(
                    labelText: 'Título',
                    hintText: 'Ex: Conclusão da fundação',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final trimmed = value?.trim() ?? '';
                    if (trimmed.isEmpty) {
                      return 'Informe o título do marco.';
                    }
                    if (trimmed.length > 200) {
                      return 'O título deve ter no máximo 200 caracteres.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('publicar_marco_descricao_field'),
                  controller: _descricaoController,
                  enabled: !_isSubmitting,
                  maxLines: 3,
                  minLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Descrição',
                    hintText: 'Detalhes sobre o marco do lote',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final trimmed = value?.trim() ?? '';
                    if (trimmed.length > 2000) {
                      return 'A descrição deve ter no máximo 2000 caracteres.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth < 380) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          categoriaField,
                          const SizedBox(height: 12),
                          dataField,
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: categoriaField),
                        const SizedBox(width: 12),
                        Expanded(child: dataField),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  key: const ValueKey('publicar_marco_visivel_switch'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Visível para o investidor'),
                  value: _visivelInvestidor,
                  onChanged: _isSubmitting
                      ? null
                      : (value) {
                          setState(() {
                            _visivelInvestidor = value;
                          });
                        },
                ),
                if (_submitError != null) ...[
                  const SizedBox(height: 8),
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
          key: const ValueKey('publicar_marco_confirmar_button'),
          onPressed: _isSubmitting ? null : _publicarMarco,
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
              : const Text('Publicar Marco'),
        ),
      ],
    );
  }
}
