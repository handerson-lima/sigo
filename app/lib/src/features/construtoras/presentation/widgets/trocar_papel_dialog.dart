import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design_system/sigo_theme.dart';
import '../../../obras/data/obra_members_repository.dart';
import '../membros_providers.dart';

/// Dialog pré-preenchida para trocar papel e módulos de um vínculo obra (Epic 10.1).
///
/// Recebe o estado atual do vínculo ([isAdminAtual], [modulesAtuais]) e permite
/// ao admin/owner alterar papel (Operário ↔ Admin da obra) e módulos de acesso,
/// chamando `setMembership` via [ObraMembersRepository].
class TrocarPapelDialog extends ConsumerStatefulWidget {
  final String construtoraId;
  final String obraId;
  final String obraNome;
  final String userId;
  final String membroIdentificador;
  final bool isAdminAtual;
  final List<String> modulesAtuais;

  static const Key papelDropdownKey = Key('trocar-papel-dropdown');
  static const Key moduloDiarioKey = Key('modulo-diario');
  static const Key moduloLotesKey = Key('modulo-lotes');
  static const Key moduloEstoqueKey = Key('modulo-estoque');

  const TrocarPapelDialog({
    super.key,
    required this.construtoraId,
    required this.obraId,
    required this.obraNome,
    required this.userId,
    required this.membroIdentificador,
    required this.isAdminAtual,
    required this.modulesAtuais,
  });

  static Future<void> show({
    required BuildContext context,
    required String construtoraId,
    required String obraId,
    required String obraNome,
    required String userId,
    required String membroIdentificador,
    required bool isAdminAtual,
    required List<String> modulesAtuais,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => TrocarPapelDialog(
        construtoraId: construtoraId,
        obraId: obraId,
        obraNome: obraNome,
        userId: userId,
        membroIdentificador: membroIdentificador,
        isAdminAtual: isAdminAtual,
        modulesAtuais: modulesAtuais,
      ),
    );
  }

  @override
  ConsumerState<TrocarPapelDialog> createState() => _TrocarPapelDialogState();
}

class _TrocarPapelDialogState extends ConsumerState<TrocarPapelDialog> {
  late String _selectedRole;
  late Map<String, bool> _modules;
  bool _isSubmitting = false;
  String? _errorMessage;

  static const Map<String, String> _roleLabels = {
    'operario': 'Operário',
    'admin': 'Admin do loteamento',
  };

  static const Map<String, String> _moduleLabels = {
    'diario': 'Diário de Loteamento',
    'lotes': 'Lotes',
    'estoque': 'Estoque',
  };

  static const Map<String, String> _moduleSummaryLabels = {
    'diario': 'Diário',
    'lotes': 'Lotes',
    'estoque': 'Estoque',
  };

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.isAdminAtual ? 'admin' : 'operario';
    _modules = {
      'diario': widget.modulesAtuais.contains('diario'),
      'lotes': widget.modulesAtuais.contains('lotes'),
      'estoque': widget.modulesAtuais.contains('estoque'),
    };
  }

  String get _rotuloPapel => _roleLabels[_selectedRole] ?? 'Operário';

  String _gerarResumo() {
    final selecionados = _modules.entries
        .where((e) => e.value)
        .map((e) => _moduleSummaryLabels[e.key] ?? e.key)
        .toList();
    final modulosTexto = selecionados.isEmpty
        ? 'nenhum módulo'
        : selecionados.join(', ');
    final obraNome = widget.obraNome.trim().isNotEmpty
        ? widget.obraNome
        : 'Loteamento ${widget.obraId}';
    return '${widget.membroIdentificador} será $_rotuloPapel em $obraNome com acesso a $modulosTexto';
  }

  Future<void> _confirmar() async {
    if (_isSubmitting) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final selectedModules = _modules.entries
        .where((e) => e.value)
        .map((e) => e.key)
        .toList();

    try {
      await ref
          .read(obraMembersRepositoryProvider)
          .setMembership(
            construtoraId: widget.construtoraId,
            obraId: widget.obraId,
            userId: widget.userId,
            role: _selectedRole,
            modules: selectedModules,
            isActive: true,
          );

      // Invalidar providers para refletir a mudança
      ref.invalidate(membrosProvider(widget.construtoraId));
      ref.invalidate(
        obraMembersProvider((
          construtoraId: widget.construtoraId,
          obraId: widget.obraId,
        )),
      );

      if (mounted) {
        final obraNome = widget.obraNome.trim().isNotEmpty
            ? widget.obraNome
            : 'Loteamento ${widget.obraId}';
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Papel atualizado em $obraNome.')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  Widget _buildModuleChip(
    SigoThemeExtension sigo, {
    required Key chipKey,
    required String moduleKey,
  }) {
    final selected = _modules[moduleKey] ?? false;
    return FilterChip(
      key: chipKey,
      label: Text(_moduleLabels[moduleKey]!),
      selected: selected,
      backgroundColor: sigo.surfaceElevated,
      selectedColor: sigo.lotCompleteBg,
      checkmarkColor: sigo.lotCompleteInk,
      labelStyle: TextStyle(
        color: selected ? sigo.lotCompleteInk : sigo.inkPrimary,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
      ),
      side: BorderSide(
        color: selected
            ? sigo.lotCompleteInk.withValues(alpha: 0.4)
            : sigo.borderHairline,
      ),
      onSelected: _isSubmitting
          ? null
          : (val) => setState(() => _modules[moduleKey] = val),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sigo = context.sigoTheme;
    return Dialog(
      backgroundColor: sigo.surfaceRaised,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: sigo.borderHairline),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 480,
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Título
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Trocar papel',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: sigo.inkPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: sigo.inkSecondary),
                    tooltip: 'Fechar',
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Membro: ${widget.membroIdentificador}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: sigo.inkSecondary,
                ),
              ),
              const SizedBox(height: 12),

              // Papel
              Text(
                'Papel no loteamento',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: sigo.inkPrimary,
                ),
              ),
              const SizedBox(height: 4),
              DropdownButtonFormField<String>(
                key: TrocarPapelDialog.papelDropdownKey,
                isExpanded: true,
                initialValue: _selectedRole,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
                items: _roleLabels.entries
                    .map(
                      (e) => DropdownMenuItem<String>(
                        value: e.key,
                        child: Text(e.value),
                      ),
                    )
                    .toList(),
                onChanged: _isSubmitting
                    ? null
                    : (val) {
                        if (val == null) return;
                        setState(() => _selectedRole = val);
                      },
              ),
              const SizedBox(height: 12),

              // Módulos
              Text(
                'Módulos de acesso',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: sigo.inkPrimary,
                ),
              ),
              _buildModuleChip(
                sigo,
                chipKey: TrocarPapelDialog.moduloDiarioKey,
                moduleKey: 'diario',
              ),
              _buildModuleChip(
                sigo,
                chipKey: TrocarPapelDialog.moduloLotesKey,
                moduleKey: 'lotes',
              ),
              _buildModuleChip(
                sigo,
                chipKey: TrocarPapelDialog.moduloEstoqueKey,
                moduleKey: 'estoque',
              ),
              const SizedBox(height: 8),

              // Resumo ao vivo
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: sigo.surfaceElevated,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: sigo.borderHairline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Resumo',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: sigo.isDark
                            ? sigo.actionBlue
                            : sigo.lotCompleteInk,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _gerarResumo(),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: sigo.inkPrimary,
                      ),
                    ),
                  ],
                ),
              ),

              // Erro
              if (_errorMessage != null) ...[
                const SizedBox(height: 8),
                Text(
                  _errorMessage!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: sigo.danger,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 16),

              // Ações
              Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  TextButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: const Text('Cancelar'),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: sigo.actionBlue,
                      foregroundColor: sigo.onAccent,
                      disabledBackgroundColor: sigo.borderHairline,
                      disabledForegroundColor: sigo.inkDisabled,
                    ),
                    onPressed: _isSubmitting ? null : _confirmar,
                    child: _isSubmitting
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: sigo.onAccent,
                            ),
                          )
                        : const Text('Confirmar'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
