import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../common_widgets/sigo_layout.dart';
import '../../../core/contracts.dart';
import '../../../design_system/sigo_theme.dart';
import '../data/rh_repository.dart';
import '../domain/equipe.dart';
import '../domain/funcionario.dart';
import 'equipe_form_dialog.dart';

class FuncionarioFormScreen extends ConsumerStatefulWidget {
  final String construtoraId;
  final Funcionario? initialFuncionario;
  final String? funcionarioId;

  const FuncionarioFormScreen({
    super.key,
    required this.construtoraId,
    this.initialFuncionario,
    this.funcionarioId,
  });

  @override
  ConsumerState<FuncionarioFormScreen> createState() =>
      _FuncionarioFormScreenState();
}

class _FuncionarioFormScreenState extends ConsumerState<FuncionarioFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _cpfController = TextEditingController();
  final _roleController = TextEditingController();
  final _baseSalaryController = TextEditingController();
  final _additionalCostsController = TextEditingController();

  String _employmentType = 'clt';
  String _salaryBasis = 'mensal';
  String? _teamId;
  Equipe? _recentlyCreatedEquipe;
  bool _isSaving = false;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _baseSalaryController.addListener(() => setState(() {}));
    _additionalCostsController.addListener(() => setState(() {}));

    if (widget.initialFuncionario != null) {
      _populateFields(widget.initialFuncionario);
      _isInitialized = true;
    } else if (widget.funcionarioId == null) {
      _isInitialized = true;
    }
  }

  void _populateFields(Funcionario? f) {
    if (f == null) return;
    _nameController.text = f.name;
    _cpfController.text = f.formattedCpf;
    _roleController.text = f.role;
    _baseSalaryController.text = (f.baseSalaryCents / 100.0).toStringAsFixed(2);
    _additionalCostsController.text = f.additionalCostsCents > 0
        ? (f.additionalCostsCents / 100.0).toStringAsFixed(2)
        : '0.00';
    _employmentType = f.employmentType;
    _salaryBasis = f.salaryBasis;
    _teamId = f.teamId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _cpfController.dispose();
    _roleController.dispose();
    _baseSalaryController.dispose();
    _additionalCostsController.dispose();
    super.dispose();
  }

  int _parseCents(String text) {
    if (text.trim().isEmpty) return 0;
    try {
      return parseCurrencyToCents(text);
    } catch (_) {
      return 0;
    }
  }

  int get _currentDailyRateCents {
    final base = _parseCents(_baseSalaryController.text);
    final add = _parseCents(_additionalCostsController.text);
    return Funcionario.calculateDailyRate(
      salaryBasis: _salaryBasis,
      baseSalaryCents: base,
      additionalCostsCents: add,
    );
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    final sigo = context.sigoTheme;
    final cpfText = _cpfController.text.trim();
    if (!Funcionario.isValidCpf(cpfText)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'CPF inválido. Verifique os números digitados.',
            style: TextStyle(color: sigo.lotDelayedInk),
          ),
          backgroundColor: sigo.isDark
              ? sigo.surfaceElevated
              : sigo.lotDelayedBg,
        ),
      );
      return;
    }

    final baseCents = _parseCents(_baseSalaryController.text);
    if (baseCents <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'O salário base ou diária deve ser maior que zero.',
            style: TextStyle(color: sigo.lotDelayedInk),
          ),
          backgroundColor: sigo.isDark
              ? sigo.surfaceElevated
              : sigo.lotDelayedBg,
        ),
      );
      return;
    }

    final addCents = _parseCents(_additionalCostsController.text);

    setState(() => _isSaving = true);
    try {
      final isEditing =
          widget.initialFuncionario != null || widget.funcionarioId != null;
      final id =
          widget.initialFuncionario?.id ??
          widget.funcionarioId ??
          const Uuid().v4();

      final funcionario = Funcionario(
        id: id,
        construtoraId: widget.construtoraId,
        name: _nameController.text.trim(),
        cpf: cpfText.replaceAll(RegExp(r'\D'), ''),
        role: _roleController.text.trim(),
        teamId: _teamId,
        employmentType: _employmentType,
        salaryBasis: _salaryBasis,
        baseSalaryCents: baseCents,
        additionalCostsCents: addCents,
        isActive: widget.initialFuncionario?.isActive ?? true,
        schemaVersion: 1,
        createdAt: widget.initialFuncionario?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
      );

      if (isEditing) {
        await ref.read(rhRepositoryProvider).updateFuncionario(funcionario);
      } else {
        await ref.read(rhRepositoryProvider).createFuncionario(funcionario);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isEditing
                  ? 'Colaborador atualizado com sucesso!'
                  : 'Colaborador cadastrado com sucesso!',
              style: TextStyle(color: sigo.lotOnTimeInk),
            ),
            backgroundColor: sigo.isDark
                ? sigo.surfaceElevated
                : sigo.lotOnTimeBg,
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Erro ao salvar colaborador: $e',
              style: TextStyle(color: sigo.lotDelayedInk),
            ),
            backgroundColor: sigo.isDark
                ? sigo.surfaceElevated
                : sigo.lotDelayedBg,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing =
        widget.initialFuncionario != null || widget.funcionarioId != null;

    if (!_isInitialized && widget.funcionarioId != null) {
      final listAsync = ref.watch(
        funcionariosStreamProvider(widget.construtoraId),
      );
      return SigoLayout(
        title: isEditing ? 'Editar Colaborador' : 'Novo Colaborador',
        activeRoute: '/construtoras/${widget.construtoraId}/rh/funcionarios',
        child: listAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Erro ao carregar dados: $e')),
          data: (funcionarios) {
            Funcionario? f;
            for (final func in funcionarios) {
              if (func.id == widget.funcionarioId) {
                f = func;
                break;
              }
            }
            Future.microtask(() {
              if (mounted && !_isInitialized) {
                setState(() {
                  _populateFields(f);
                  _isInitialized = true;
                });
              }
            });
            return const Center(child: CircularProgressIndicator());
          },
        ),
      );
    }

    final sigo = context.sigoTheme;
    final equipesAsync = ref.watch(equipesStreamProvider(widget.construtoraId));
    final dailyRateCents = _currentDailyRateCents;

    return SigoLayout(
      title: isEditing ? 'Editar Colaborador' : 'Novo Colaborador',
      activeRoute: '/construtoras/${widget.construtoraId}/rh/funcionarios',
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    color: sigo.surfaceRaised,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: sigo.borderHairline),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Identificação do Profissional',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            key: const Key('funcionario_name_input'),
                            controller: _nameController,
                            decoration: const InputDecoration(
                              labelText: 'Nome Completo *',
                              hintText: 'Ex: João da Silva',
                              prefixIcon: Icon(Icons.person),
                              border: OutlineInputBorder(),
                            ),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) {
                                return 'Nome é obrigatório';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: TextFormField(
                                  key: const Key('funcionario_cpf_input'),
                                  controller: _cpfController,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    labelText: 'CPF *',
                                    hintText: '000.000.000-00',
                                    prefixIcon: Icon(Icons.badge),
                                    border: OutlineInputBorder(),
                                  ),
                                  validator: (val) {
                                    if (val == null || val.trim().isEmpty) {
                                      return 'CPF é obrigatório';
                                    }
                                    if (!Funcionario.isValidCpf(val)) {
                                      return 'CPF inválido';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                flex: 2,
                                child: TextFormField(
                                  key: const Key('funcionario_role_input'),
                                  controller: _roleController,
                                  decoration: const InputDecoration(
                                    labelText: 'Cargo / Função *',
                                    hintText: 'Ex: Pedreiro, Eletricista',
                                    prefixIcon: Icon(Icons.work),
                                    border: OutlineInputBorder(),
                                  ),
                                  validator: (val) {
                                    if (val == null || val.trim().isEmpty) {
                                      return 'Cargo é obrigatório';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          equipesAsync.when(
                            loading: () => const LinearProgressIndicator(),
                            error: (_, _) => const SizedBox.shrink(),
                            data: (equipes) {
                              final activeEquipes = equipes
                                  .where((e) => e.isActive)
                                  .toList();
                              if (_recentlyCreatedEquipe != null &&
                                  !activeEquipes.any(
                                    (e) => e.id == _recentlyCreatedEquipe!.id,
                                  )) {
                                activeEquipes.add(_recentlyCreatedEquipe!);
                              }
                              final hasSelectedTeam =
                                  _teamId != null &&
                                  activeEquipes.any((e) => e.id == _teamId);
                              final effectiveTeamId = hasSelectedTeam
                                  ? _teamId
                                  : null;

                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  DropdownButtonFormField<String?>(
                                    key: const Key('funcionario_team_select'),
                                    isExpanded: true,
                                    initialValue: effectiveTeamId,
                                    decoration: const InputDecoration(
                                      labelText:
                                          'Equipe de Trabalho (Opcional)',
                                      prefixIcon: Icon(Icons.groups),
                                      border: OutlineInputBorder(),
                                    ),
                                    items: [
                                      const DropdownMenuItem<String?>(
                                        value: null,
                                        child: Text('Sem equipe vinculada'),
                                      ),
                                      ...activeEquipes.map(
                                        (e) => DropdownMenuItem<String?>(
                                          value: e.id,
                                          child: Text(e.name),
                                        ),
                                      ),
                                    ],
                                    onChanged: (val) =>
                                        setState(() => _teamId = val),
                                  ),
                                  const SizedBox(height: 6),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton.icon(
                                      key: const Key(
                                        'btn_inline_create_equipe',
                                      ),
                                      onPressed: _isSaving
                                          ? null
                                          : () async {
                                              final created =
                                                  await showEquipeFormDialog(
                                                    context,
                                                    construtoraId:
                                                        widget.construtoraId,
                                                  );
                                              if (created != null && mounted) {
                                                setState(() {
                                                  _recentlyCreatedEquipe =
                                                      created;
                                                  _teamId = created.id;
                                                });
                                              }
                                            },
                                      icon: const Icon(
                                        Icons.group_add_outlined,
                                        size: 18,
                                      ),
                                      label: const Text('+ Nova equipe'),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Card(
                    color: sigo.surfaceRaised,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: sigo.borderHairline),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Regime Contratual & Remuneração',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  key: const Key(
                                    'funcionario_employment_select',
                                  ),
                                  isExpanded: true,
                                  initialValue: _employmentType,
                                  decoration: const InputDecoration(
                                    labelText: 'Regime de Contratação',
                                    prefixIcon: Icon(Icons.description),
                                    border: OutlineInputBorder(),
                                  ),
                                  items: const [
                                    DropdownMenuItem(
                                      value: 'clt',
                                      child: Text('CLT (Carteira Assinada)'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'pj',
                                      child: Text('PJ (Pessoa Jurídica)'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'avulso',
                                      child: Text('Diarista / Avulso'),
                                    ),
                                  ],
                                  onChanged: (val) {
                                    if (val != null) {
                                      setState(() {
                                        _employmentType = val;
                                        if (val == 'avulso') {
                                          _salaryBasis = 'diaria';
                                        }
                                      });
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  key: const Key('funcionario_basis_select'),
                                  isExpanded: true,
                                  initialValue: _salaryBasis,
                                  decoration: const InputDecoration(
                                    labelText: 'Base Salarial',
                                    prefixIcon: Icon(Icons.schedule),
                                    border: OutlineInputBorder(),
                                  ),
                                  items: const [
                                    DropdownMenuItem(
                                      value: 'mensal',
                                      child: Text('Salário Mensal'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'diaria',
                                      child: Text('Diária'),
                                    ),
                                  ],
                                  onChanged: (val) {
                                    if (val != null) {
                                      setState(() => _salaryBasis = val);
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  key: const Key('funcionario_salary_input'),
                                  controller: _baseSalaryController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  decoration: InputDecoration(
                                    labelText: _salaryBasis == 'diaria'
                                        ? 'Valor da Diária (R\$) *'
                                        : 'Salário Base Mensal (R\$) *',
                                    hintText: '0.00',
                                    prefixText: 'R\$ ',
                                    border: const OutlineInputBorder(),
                                  ),
                                  validator: (val) {
                                    if (val == null || val.trim().isEmpty) {
                                      return 'Informe o valor';
                                    }
                                    if (_parseCents(val) <= 0) {
                                      return 'Valor deve ser positivo';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: TextFormField(
                                  key: const Key(
                                    'funcionario_additional_input',
                                  ),
                                  controller: _additionalCostsController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  decoration: const InputDecoration(
                                    labelText: 'Encargos / Benefícios (R\$)',
                                    hintText: '0.00',
                                    prefixText: 'R\$ ',
                                    border: OutlineInputBorder(),
                                    helperText: 'Mensal ou por diária',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: sigo.infoBg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: sigo.infoInk.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: sigo.infoInk.withValues(
                                    alpha: 0.15,
                                  ),
                                  child: Icon(
                                    Icons.calculate,
                                    color: sigo.infoInk,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Taxa Diária para Apropriação em Lotes:',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                          color: sigo.infoInk,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${formatCents(dailyRateCents)} / dia',
                                        key: const Key(
                                          'daily_rate_preview_text',
                                        ),
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          color: sigo.infoInk,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        _salaryBasis == 'mensal'
                                            ? '(Cálculo: [Salário + Encargos] ÷ 30 dias corridos)'
                                            : '(Cálculo: [Diária + Encargos Adicionais])',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: sigo.inkSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: _isSaving ? null : () => context.pop(),
                        child: const Text('Cancelar'),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        key: const Key('btn_save_funcionario'),
                        onPressed: _isSaving ? null : _handleSave,
                        icon: _isSaving
                            ? SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: sigo.onAccent,
                                ),
                              )
                            : const Icon(Icons.check),
                        label: Text(
                          _isSaving
                              ? 'Salvando...'
                              : (isEditing ? 'Salvar Alterações' : 'Cadastrar'),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: sigo.actionBlue,
                          foregroundColor: sigo.onAccent,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 14,
                          ),
                        ),
                      ),
                    ],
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
