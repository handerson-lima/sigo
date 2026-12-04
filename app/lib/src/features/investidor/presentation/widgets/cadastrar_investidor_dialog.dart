import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';

import '../../../../design_system/sigo_theme.dart';
import '../../application/investidor_providers.dart';
import '../../domain/investidor_models.dart';
import '../utils/invite_link_builder.dart';

/// Diálogo administrativo para cadastrar um investidor diretamente com senha
/// provisória e opção de aprovação imediata.
class CadastrarInvestidorDialog extends ConsumerStatefulWidget {
  final String construtoraId;
  final Uri? inviteBaseUri;
  final void Function(CadastroInvestidorAdminResult result)? onCreated;

  const CadastrarInvestidorDialog({
    super.key,
    required this.construtoraId,
    this.inviteBaseUri,
    this.onCreated,
  });

  /// Abre o diálogo de cadastro direto e retorna o resultado criado, se houver.
  static Future<CadastroInvestidorAdminResult?> show(
    BuildContext context, {
    required String construtoraId,
    Uri? inviteBaseUri,
    void Function(CadastroInvestidorAdminResult result)? onCreated,
  }) {
    return showDialog<CadastroInvestidorAdminResult?>(
      context: context,
      barrierDismissible: false,
      builder: (context) => CadastrarInvestidorDialog(
        construtoraId: construtoraId,
        inviteBaseUri: inviteBaseUri,
        onCreated: onCreated,
      ),
    );
  }

  @override
  ConsumerState<CadastrarInvestidorDialog> createState() =>
      _CadastrarInvestidorDialogState();
}

class _CadastrarInvestidorDialogState
    extends ConsumerState<CadastrarInvestidorDialog> {
  static final RegExp _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  final _formKey = GlobalKey<FormState>();
  final _nomeController = TextEditingController();
  final _cpfController = TextEditingController();
  final _telefoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _senhaController = TextEditingController();
  final _cpfMask = MaskTextInputFormatter(
    mask: '###.###.###-##',
    filter: {'#': RegExp(r'[0-9]')},
  );

  bool _aprovarImediato = true;
  bool _obscureSenha = true;
  bool _isSubmitting = false;
  String? _errorMessage;
  CadastroInvestidorAdminResult? _createdResult;

  @override
  void dispose() {
    _nomeController.dispose();
    _cpfController.dispose();
    _telefoneController.dispose();
    _emailController.dispose();
    _senhaController.dispose();
    super.dispose();
  }

  String _extrairDigitos(String value) => value.replaceAll(RegExp(r'\D'), '');

  String _formatarErro(Object? error) {
    final cleaned = error?.toString().replaceFirst('Exception: ', '').trim();
    if (cleaned != null && cleaned.isNotEmpty) {
      return cleaned;
    }
    return 'Não foi possível cadastrar o investidor.';
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    setState(() {
      _errorMessage = null;
    });

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final nome = _nomeController.text.trim();
    final cpf = _extrairDigitos(_cpfController.text);
    final telefone = _telefoneController.text.trim();
    final email = _emailController.text.trim().toLowerCase();
    final rawSenha = _senhaController.text;
    final senhaProvisoria = rawSenha.trim().isEmpty ? null : rawSenha;
    final statusAprovacao = _aprovarImediato
        ? StatusAprovacao.aprovado
        : StatusAprovacao.pendente;

    setState(() {
      _isSubmitting = true;
    });

    try {
      final result = await ref
          .read(investidorActionControllerProvider.notifier)
          .cadastrarInvestidorPeloAdmin(
            construtoraId: widget.construtoraId.trim(),
            nome: nome,
            email: email,
            cpf: cpf,
            telefone: telefone,
            statusAprovacao: statusAprovacao,
            senhaProvisoria: senhaProvisoria,
          );

      if (!mounted) return;

      if (result == null) {
        final actionError = ref.read(investidorActionControllerProvider).error;
        setState(() {
          _isSubmitting = false;
          _errorMessage = _formatarErro(actionError);
        });
        return;
      }

      widget.onCreated?.call(result);
      setState(() {
        _isSubmitting = false;
        _createdResult = result;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorMessage = _formatarErro(error);
      });
    }
  }

  Future<void> _copiarDadosAcesso(CadastroInvestidorAdminResult result) async {
    final portalLink = buildInvestidorPortalLoginLink(
      baseUri: widget.inviteBaseUri,
    );
    final texto =
        'Acesso ao Portal do Investidor\n'
        'Link: $portalLink\n'
        'E-mail: ${result.email}\n'
        'Senha provisória: ${result.senhaProvisoria}';
    await Clipboard.setData(ClipboardData(text: texto));
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(
      context,
    )?.showSnackBar(const SnackBar(content: Text('Dados de acesso copiados!')));
  }

  @override
  Widget build(BuildContext context) {
    final sigo = context.sigoTheme;
    final result = _createdResult;
    return Dialog(
      backgroundColor: sigo.surfaceRaised,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: result == null
              ? _buildFormContent(context)
              : _buildSuccessContent(context, result),
        ),
      ),
    );
  }

  Widget _buildFormContent(BuildContext context) {
    final theme = Theme.of(context);
    final sigo = context.sigoTheme;

    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.person_add_alt_1, color: sigo.actionBlue),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Cadastrar Investidor',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: sigo.inkPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Crie a conta do investidor e gere os dados de acesso para envio.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: sigo.inkSecondary,
            ),
          ),
          const SizedBox(height: 16),
          if (_errorMessage != null) ...[
            Container(
              key: const Key('cad-inv-error-banner'),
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
                  Icon(Icons.error_outline, color: sigo.danger, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: sigo.lotDelayedInk,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          TextFormField(
            key: const Key('cad-inv-nome'),
            controller: _nomeController,
            enabled: !_isSubmitting,
            decoration: const InputDecoration(
              labelText: 'Nome completo',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.person_outline),
            ),
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            validator: (value) {
              final trimmed = value?.trim() ?? '';
              if (trimmed.isEmpty) {
                return 'Informe o nome completo';
              }
              if (trimmed.length > 200) {
                return 'O nome deve ter no máximo 200 caracteres';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const Key('cad-inv-cpf'),
            controller: _cpfController,
            enabled: !_isSubmitting,
            style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
            decoration: const InputDecoration(
              labelText: 'CPF',
              hintText: '000.000.000-00',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.badge_outlined),
            ),
            keyboardType: TextInputType.number,
            inputFormatters: [_cpfMask],
            textInputAction: TextInputAction.next,
            validator: (value) {
              final digits = _extrairDigitos(value ?? '');
              if (digits.length != 11) {
                return 'Informe um CPF válido com 11 dígitos numéricos';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const Key('cad-inv-telefone'),
            controller: _telefoneController,
            enabled: !_isSubmitting,
            style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
            decoration: const InputDecoration(
              labelText: 'Telefone / WhatsApp',
              hintText: '(11) 99999-9999',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.phone_outlined),
            ),
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            validator: (value) {
              final trimmed = value?.trim() ?? '';
              if (trimmed.isEmpty) {
                return 'Informe o telefone / WhatsApp';
              }
              if (trimmed.length < 8 || trimmed.length > 30) {
                return 'O telefone deve ter entre 8 e 30 caracteres';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const Key('cad-inv-email'),
            controller: _emailController,
            enabled: !_isSubmitting,
            decoration: const InputDecoration(
              labelText: 'E-mail',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.email_outlined),
            ),
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            validator: (value) {
              final trimmed = value?.trim() ?? '';
              if (trimmed.isEmpty) {
                return 'Informe o e-mail';
              }
              if (trimmed.length > 254) {
                return 'O e-mail deve ter no máximo 254 caracteres';
              }
              if (!_emailRegex.hasMatch(trimmed)) {
                return 'Informe um e-mail válido';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const Key('cad-inv-senha'),
            controller: _senhaController,
            enabled: !_isSubmitting,
            obscureText: _obscureSenha,
            decoration: InputDecoration(
              labelText: 'Senha provisória (opcional)',
              helperText:
                  'Deixe vazio para gerar uma senha segura automaticamente',
              helperMaxLines: 2,
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                tooltip: _obscureSenha ? 'Mostrar senha' : 'Ocultar senha',
                onPressed: _isSubmitting
                    ? null
                    : () => setState(() => _obscureSenha = !_obscureSenha),
                icon: Icon(
                  _obscureSenha
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _isSubmitting ? null : _submit(),
            validator: (value) {
              if (value != null && value.trim().isNotEmpty) {
                if (value.length < 8 || value.length > 128) {
                  return 'A senha provisória deve ter entre 8 e 128 caracteres';
                }
              }
              return null;
            },
          ),
          const SizedBox(height: 8),
          CheckboxListTile(
            key: const Key('cad-inv-aprovar-imediato'),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _aprovarImediato,
            onChanged: _isSubmitting
                ? null
                : (checked) {
                    setState(() {
                      _aprovarImediato = checked ?? true;
                    });
                  },
            title: const Text('Aprovar acesso imediatamente'),
            subtitle: const Text(
              'O investidor já poderá acessar o portal assim que fizer login.',
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: [
              TextButton(
                onPressed: _isSubmitting
                    ? null
                    : () => Navigator.of(context).pop(),
                child: const Text('Cancelar'),
              ),
              ElevatedButton(
                onPressed: _isSubmitting ? null : _submit,
                style: ElevatedButton.styleFrom(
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
                    : const Text('Cadastrar Investidor'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessContent(
    BuildContext context,
    CadastroInvestidorAdminResult result,
  ) {
    final theme = Theme.of(context);
    final sigo = context.sigoTheme;
    final isAprovado = result.statusAprovacao == StatusAprovacao.aprovado;
    final statusBg = isAprovado ? sigo.lotOnTimeBg : sigo.lotPausedBg;
    final statusInk = isAprovado ? sigo.lotOnTimeInk : sigo.lotPausedInk;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(
              Icons.check_circle_outline,
              color: sigo.lotOnTimeInk,
              size: 32,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Investidor cadastrado!',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: sigo.inkPrimary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: sigo.surfaceElevated,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: sigo.borderHairline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                result.nome,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: sigo.inkPrimary,
                ),
              ),
              const SizedBox(height: 4),
              SelectableText(
                result.email,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: sigo.inkSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: statusInk.withValues(alpha: 0.35)),
                ),
                child: Text(
                  result.statusAprovacao.label,
                  style: TextStyle(
                    color: statusInk,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Senha provisória',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: sigo.inkSecondary,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: sigo.surfaceBase,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: sigo.borderHairline),
                ),
                child: SelectableText(
                  result.senhaProvisoria,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.6,
                    color: sigo.inkPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              key: const Key('btn-copiar-credenciais-investidor'),
              onPressed: () => _copiarDadosAcesso(result),
              icon: const Icon(Icons.copy_outlined, size: 18),
              label: const Text('Copiar dados de acesso'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(result),
              style: FilledButton.styleFrom(
                backgroundColor: sigo.actionBlue,
                foregroundColor: sigo.onAccent,
              ),
              child: const Text('Concluir'),
            ),
          ],
        ),
      ],
    );
  }
}
