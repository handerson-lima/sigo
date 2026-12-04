import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../design_system/sigo_theme.dart';
import '../../../lotes/domain/lote.dart';
import '../../application/investidor_providers.dart';
import '../../data/investidor_repository.dart';
import '../../domain/investidor_models.dart';
import '../utils/decimal_parser.dart';

/// Callback para seleção do PDF de contrato do aporte.
typedef PickContratoPdfCallback =
    Future<({String name, Uint8List bytes})?> Function();

/// Diálogo administrativo para registrar um novo aporte financeiro e vincular
/// um investidor a um lote, com cálculo automático de rentabilidade em tempo real.
class NovoAporteDialog extends ConsumerStatefulWidget {
  final String construtoraId;
  final InvestidorProfile? investidorInicial;
  final List<Lote>? lotesOverride;
  final PickContratoPdfCallback? onPickContratoPdf;
  final FirebaseFirestore? firestore;

  const NovoAporteDialog({
    super.key,
    required this.construtoraId,
    this.investidorInicial,
    this.lotesOverride,
    this.onPickContratoPdf,
    this.firestore,
  });

  /// Abre o diálogo de criação de aporte e retorna `true` se salvo com sucesso.
  static Future<bool?> show(
    BuildContext context, {
    required String construtoraId,
    InvestidorProfile? investidorInicial,
    List<Lote>? lotesOverride,
    PickContratoPdfCallback? onPickContratoPdf,
    FirebaseFirestore? firestore,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => NovoAporteDialog(
        construtoraId: construtoraId,
        investidorInicial: investidorInicial,
        lotesOverride: lotesOverride,
        onPickContratoPdf: onPickContratoPdf,
        firestore: firestore,
      ),
    );
  }

  @override
  ConsumerState<NovoAporteDialog> createState() => _NovoAporteDialogState();
}

class _NovoAporteDialogState extends ConsumerState<NovoAporteDialog> {
  final _formKey = GlobalKey<FormState>();
  final _valorController = TextEditingController();
  final _taxaController = TextEditingController();
  final _prazoController = TextEditingController();

  final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: r'R$',
  );
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');

  String? _selectedInvestidorId;
  String? _selectedLoteId;
  DateTime _dataInicio = _todayDateOnly();
  bool _aprovarInvestidorAoSalvar = true;
  bool _reativarInvestidorBloqueado = false;

  List<Lote> _lotes = const [];
  bool _loadingLotes = false;
  String? _lotesError;

  ({String name, Uint8List bytes})? _contratoPdf;
  String? _contratoError;
  String? _submitError;
  bool _isSubmitting = false;

  static DateTime _todayDateOnly() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void initState() {
    super.initState();
    _selectedInvestidorId = widget.investidorInicial?.uid;
    _valorController.addListener(_onCalculoInputsChanged);
    _taxaController.addListener(_onCalculoInputsChanged);
    _prazoController.addListener(_onCalculoInputsChanged);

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

  Future<void> _selecionarContratoPdf() async {
    setState(() {
      _contratoError = null;
    });

    try {
      ({String name, Uint8List bytes})? picked;

      if (widget.onPickContratoPdf != null) {
        picked = await widget.onPickContratoPdf!();
      } else {
        final files = await FilePicker.pickFiles(
          type: FileType.custom,
          allowedExtensions: const ['pdf'],
        );
        if (files.isNotEmpty) {
          final file = files.first;
          final bytes = await file.xFile.readAsBytes();
          picked = (name: file.name, bytes: bytes);
        }
      }

      if (picked == null || !mounted) return;

      InvestidorRepository.validarArquivoUpload(
        sizeBytes: picked.bytes.lengthInBytes,
        contentType: 'application/pdf',
      );

      setState(() {
        _contratoPdf = picked;
        _contratoError = null;
      });
    } on ArgumentError catch (e) {
      if (!mounted) return;
      setState(() {
        _contratoError = e.message?.toString() ?? 'Arquivo PDF inválido.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _contratoError = 'Erro ao selecionar PDF: $e';
      });
    }
  }

  List<InvestidorProfile> _buildInvestidoresDisponiveis(
    List<InvestidorProfile> listFromStream,
  ) {
    final result = List<InvestidorProfile>.from(listFromStream);
    final inicial = widget.investidorInicial;
    if (inicial != null && !result.any((item) => item.uid == inicial.uid)) {
      result.insert(0, inicial);
    }
    return result;
  }

  InvestidorProfile? _findInvestidorSelecionado(
    List<InvestidorProfile> investidores,
  ) {
    if (_selectedInvestidorId == null) return null;
    for (final item in investidores) {
      if (item.uid == _selectedInvestidorId) return item;
    }
    return null;
  }

  Lote? _findLoteSelecionado() {
    if (_selectedLoteId == null) return null;
    for (final item in _lotes) {
      if (item.id == _selectedLoteId) return item;
    }
    return null;
  }

  Future<void> _rollbackUploadedContrato(String? uploadedStoragePath) async {
    if (uploadedStoragePath == null) return;
    try {
      await ref
          .read(investidorRepositoryProvider)
          .deleteArquivoInvestidor(uploadedStoragePath);
    } catch (_) {
      // Ignora falha de cleanup para preservar o erro original da criação.
    }
  }

  Future<void> _confirmarAporte(List<InvestidorProfile> investidores) async {
    if (_isSubmitting) return;

    setState(() {
      _submitError = null;
    });

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final investidor = _findInvestidorSelecionado(investidores);
    final lote = _findLoteSelecionado();
    if (investidor == null || lote == null) {
      setState(() {
        _submitError = 'Selecione um investidor e um lote válidos.';
      });
      return;
    }

    if (investidor.statusAprovacao == StatusAprovacao.bloqueado &&
        !_reativarInvestidorBloqueado) {
      setState(() {
        _submitError =
            'Confirme a reativação do investidor bloqueado antes de salvar.';
      });
      return;
    }

    final valor = parseDecimalPtBr(_valorController.text)!;
    final taxa = parseDecimalPtBr(_taxaController.text)!;
    final prazo = _parsePrazoMeses(_prazoController.text)!;

    setState(() {
      _isSubmitting = true;
    });

    String? uploadedStoragePath;
    try {
      final contrato = _contratoPdf;
      if (contrato != null) {
        uploadedStoragePath = await ref
            .read(investidorRepositoryProvider)
            .uploadArquivoInvestidor(
              investidorId: investidor.uid,
              subfolder: 'contratos',
              fileName: contrato.name,
              bytes: contrato.bytes,
              contentType: 'application/pdf',
            );
      }

      final notifier = ref.read(investidorActionControllerProvider.notifier);
      final cleanConstrutoraId = widget.construtoraId.trim();
      final empreendimentoId = lote.loteamentoId.trim().isNotEmpty
          ? lote.loteamentoId
          : cleanConstrutoraId;

      bool aporteOk = false;
      try {
        aporteOk = await notifier.criarAporte(
          construtoraId: cleanConstrutoraId,
          investidorId: investidor.uid,
          investidorNome: investidor.nome,
          empreendimentoId: empreendimentoId,
          loteId: lote.id,
          loteIdentificacao: lote.name,
          valorAportado: valor,
          taxaRetornoPercentual: taxa,
          dataInicio: _dataInicio,
          prazoMeses: prazo,
          contratoStoragePath: uploadedStoragePath,
        );
      } catch (_) {
        await _rollbackUploadedContrato(uploadedStoragePath);
        rethrow;
      }

      if (!aporteOk) {
        await _rollbackUploadedContrato(uploadedStoragePath);
        final actionState = ref.read(investidorActionControllerProvider);
        throw actionState.error ?? StateError('Não foi possível criar o aporte.');
      }

      final deveAprovar =
          (investidor.statusAprovacao == StatusAprovacao.pendente &&
              _aprovarInvestidorAoSalvar) ||
          (investidor.statusAprovacao == StatusAprovacao.bloqueado &&
              _reativarInvestidorBloqueado);

      if (deveAprovar) {
        final aprovadoOk = await notifier.atualizarStatusAprovacao(
          uid: investidor.uid,
          status: StatusAprovacao.aprovado,
        );
        if (!aprovadoOk) {
          final actionState = ref.read(investidorActionControllerProvider);
          throw actionState.error ??
              StateError('Não foi possível aprovar o investidor.');
        }
      }

      if (!mounted) return;
      final messenger = ScaffoldMessenger.maybeOf(context);
      Navigator.of(context).pop(true);
      messenger?.showSnackBar(
        const SnackBar(content: Text('Aporte registrado com sucesso.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _submitError = 'Erro ao salvar aporte: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final investidoresAsync = ref.watch(
      adminInvestidoresProvider(widget.construtoraId),
    );
    final investidores = _buildInvestidoresDisponiveis(
      investidoresAsync.value ?? const <InvestidorProfile>[],
    );
    final investidorSelecionado = _findInvestidorSelecionado(investidores);
    final isBloqueado =
        investidorSelecionado?.statusAprovacao == StatusAprovacao.bloqueado;
    final submitBlockedByBloqueado =
        isBloqueado && !_reativarInvestidorBloqueado;
    final calculo = _calcularPreview();
    final theme = Theme.of(context);
    final sigo = context.sigoTheme;

    final valorField = TextFormField(
      key: const ValueKey('novo_aporte_valor_field'),
      controller: _valorController,
      enabled: !_isSubmitting,
      style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
      keyboardType: const TextInputType.numberWithOptions(
        decimal: true,
      ),
      decoration: const InputDecoration(
        labelText: r'Valor Aportado (R$)',
        hintText: 'Ex: 100000,00',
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
      key: const ValueKey('novo_aporte_taxa_field'),
      controller: _taxaController,
      enabled: !_isSubmitting,
      style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
      keyboardType: const TextInputType.numberWithOptions(
        decimal: true,
      ),
      decoration: const InputDecoration(
        labelText: 'Taxa de Retorno (%)',
        hintText: 'Ex: 18,5',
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
      key: const ValueKey('novo_aporte_data_inicio_button'),
      onTap: _isSubmitting ? null : _selecionarDataInicio,
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Data de Início',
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
      key: const ValueKey('novo_aporte_prazo_field'),
      controller: _prazoController,
      enabled: !_isSubmitting,
      style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
      keyboardType: TextInputType.number,
      decoration: const InputDecoration(
        labelText: 'Prazo (meses)',
        hintText: 'Ex: 12',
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
      title: const Text('Novo Aporte'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (investidoresAsync.isLoading && investidores.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: LinearProgressIndicator(),
                  ),
                DropdownButtonFormField<String>(
                  key: const ValueKey('novo_aporte_investidor_dropdown'),
                  initialValue: investidorSelecionado?.uid,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Investidor',
                    border: OutlineInputBorder(),
                  ),
                  items: investidores
                      .map(
                        (inv) => DropdownMenuItem<String>(
                          value: inv.uid,
                          child: Text(
                            '${inv.nome} (${inv.statusAprovacao.label})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: _isSubmitting
                      ? null
                      : (value) {
                          setState(() {
                            _selectedInvestidorId = value;
                            _aprovarInvestidorAoSalvar = true;
                            _reativarInvestidorBloqueado = false;
                            _submitError = null;
                          });
                        },
                  validator: (value) => (value == null || value.isEmpty)
                      ? 'Selecione um investidor.'
                      : null,
                ),
                if (investidorSelecionado?.statusAprovacao ==
                    StatusAprovacao.pendente) ...[
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    key: const ValueKey('novo_aporte_aprovar_checkbox'),
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: _aprovarInvestidorAoSalvar,
                    onChanged: _isSubmitting
                        ? null
                        : (checked) {
                            setState(() {
                              _aprovarInvestidorAoSalvar = checked ?? true;
                            });
                          },
                    title: const Text('Aprovar investidor ao salvar'),
                  ),
                ],
                if (isBloqueado) ...[
                  const SizedBox(height: 10),
                  Container(
                    key: const ValueKey('novo_aporte_bloqueado_banner'),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: sigo.lotDelayedBg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: sigo.lotDelayedInk.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: sigo.danger,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Este investidor está bloqueado. Para registrar um novo aporte, confirme a reativação e aprovação abaixo.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: sigo.lotDelayedInk,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  CheckboxListTile(
                    key: const ValueKey('novo_aporte_reativar_checkbox'),
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: _reativarInvestidorBloqueado,
                    onChanged: _isSubmitting
                        ? null
                        : (checked) {
                            setState(() {
                              _reativarInvestidorBloqueado = checked ?? false;
                              if (_reativarInvestidorBloqueado) {
                                _submitError = null;
                              }
                            });
                          },
                    title: const Text(
                      'Reativar e aprovar este investidor ao salvar',
                    ),
                  ),
                ],
                const SizedBox(height: 12),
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
                  key: const ValueKey('novo_aporte_lote_dropdown'),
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
                  key: const ValueKey('novo_aporte_calculo_card'),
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
                        _CalculoLinha(
                          label: 'Lucro Estimado',
                          value: calculo != null
                              ? _currencyFormat.format(calculo.lucro)
                              : '--',
                        ),
                        const SizedBox(height: 4),
                        _CalculoLinha(
                          label: 'Valor Total a Receber',
                          value: calculo != null
                              ? _currencyFormat.format(calculo.total)
                              : '--',
                          highlight: true,
                        ),
                        const SizedBox(height: 4),
                        _CalculoLinha(
                          label: 'Data de Vencimento',
                          value: calculo != null
                              ? _dateFormat.format(calculo.vencimento)
                              : '--',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      key: const ValueKey('novo_aporte_anexar_pdf_button'),
                      onPressed: _isSubmitting ? null : _selecionarContratoPdf,
                      icon: const Icon(Icons.picture_as_pdf),
                      label: const Text('Anexar Contrato (PDF)'),
                    ),
                    if (_contratoPdf != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              _contratoPdf!.name,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                          IconButton(
                            key: const ValueKey(
                              'novo_aporte_remover_pdf_button',
                            ),
                            tooltip: 'Remover anexo',
                            onPressed: _isSubmitting
                                ? null
                                : () {
                                    setState(() {
                                      _contratoPdf = null;
                                      _contratoError = null;
                                    });
                                  },
                            icon: const Icon(Icons.close, size: 18),
                          ),
                        ],
                      ),
                  ],
                ),
                if (_contratoError != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _contratoError!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: sigo.danger,
                    ),
                  ),
                ],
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
          key: const ValueKey('novo_aporte_confirmar_button'),
          onPressed: (_isSubmitting || submitBlockedByBloqueado)
              ? null
              : () => _confirmarAporte(investidores),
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
              : const Text('Confirmar Aporte'),
        ),
      ],
    );
  }
}

class _CalculoLinha extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _CalculoLinha({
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
