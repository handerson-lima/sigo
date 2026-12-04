import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../authentication/data/auth_repository.dart';
import '../../application/investidor_providers.dart';
import '../../domain/investidor_models.dart';
import '../theme/investidor_theme.dart';
import '../widgets/investidor_portal_shell.dart';

/// Tela de perfil, dados bancários e alteração de senha do Portal do Investidor.
class InvestidorPerfilScreen extends ConsumerStatefulWidget {
  const InvestidorPerfilScreen({super.key});

  @override
  ConsumerState<InvestidorPerfilScreen> createState() =>
      _InvestidorPerfilScreenState();
}

class _InvestidorPerfilScreenState
    extends ConsumerState<InvestidorPerfilScreen> {
  final _perfilFormKey = GlobalKey<FormState>();
  final _senhaFormKey = GlobalKey<FormState>();

  final _nomeController = TextEditingController();
  final _telefoneController = TextEditingController();

  final _bancoController = TextEditingController();
  final _agenciaController = TextEditingController();
  final _contaController = TextEditingController();
  final _chavePixController = TextEditingController();
  final _titularCpfController = TextEditingController();

  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  String _tipoConta = 'corrente';
  String? _hydratedUid;
  bool _isChangingPassword = false;
  bool _obscureCurrentPassword = true;
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void dispose() {
    _nomeController.dispose();
    _telefoneController.dispose();
    _bancoController.dispose();
    _agenciaController.dispose();
    _contaController.dispose();
    _chavePixController.dispose();
    _titularCpfController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _syncControllersIfNeeded(InvestidorProfile profile) {
    if (_hydratedUid == profile.uid) return;
    _hydratedUid = profile.uid;
    _nomeController.text = profile.nome;
    _telefoneController.text = profile.telefone;

    final banco = profile.dadosBancarios;
    _bancoController.text = banco?.banco ?? '';
    _agenciaController.text = banco?.agencia ?? '';
    _contaController.text = banco?.conta ?? '';
    _tipoConta = banco?.tipoConta == 'poupanca' ? 'poupanca' : 'corrente';
    _chavePixController.text = banco?.chavePix ?? '';
    _titularCpfController.text = banco?.titularCpf ?? '';
  }

  void _voltarParaDashboard() {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go('/investidor/dashboard');
      return;
    }
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _handleSignOut() async {
    try {
      await ref.read(authRepositoryProvider).signOut();
    } catch (error) {
      if (!mounted) return;
      _showSnackBar(_cleanErrorMessage(error), isError: true);
    }
  }

  Future<void> _salvarPerfil(InvestidorProfile profile) async {
    if (!(_perfilFormKey.currentState?.validate() ?? false)) return;

    final pix = _chavePixController.text.trim();
    final dadosBancarios = DadosBancarios(
      banco: _bancoController.text.trim(),
      agencia: _agenciaController.text.trim(),
      conta: _contaController.text.trim(),
      tipoConta: _tipoConta,
      chavePix: pix.isEmpty ? null : pix,
      titularCpf: _digitsOnly(_titularCpfController.text),
    );

    final ok = await ref
        .read(investidorActionControllerProvider.notifier)
        .atualizarPerfilBasico(
          uid: profile.uid,
          nome: _nomeController.text.trim(),
          telefone: _telefoneController.text.trim(),
          dadosBancarios: dadosBancarios,
        );

    if (!mounted) return;
    if (ok) {
      _showSnackBar('Dados salvos com sucesso.');
      return;
    }

    final error = ref.read(investidorActionControllerProvider).error;
    _showSnackBar(
      error != null
          ? _cleanErrorMessage(error)
          : 'Não foi possível salvar os dados. Tente novamente.',
      isError: true,
    );
  }

  Future<void> _alterarSenha() async {
    if (!(_senhaFormKey.currentState?.validate() ?? false)) return;

    setState(() => _isChangingPassword = true);
    try {
      await ref
          .read(authRepositoryProvider)
          .changePassword(
            currentPassword: _currentPasswordController.text,
            newPassword: _newPasswordController.text,
          );
      if (!mounted) return;
      _currentPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
      _showSnackBar('Senha alterada com sucesso.');
    } catch (error) {
      if (!mounted) return;
      _showSnackBar(_cleanErrorMessage(error), isError: true);
    } finally {
      if (mounted) {
        setState(() => _isChangingPassword = false);
      }
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError
              ? const Color(0xFFDC2626)
              : const Color(0xFF059669),
        ),
      );
  }

  String _cleanErrorMessage(Object error) {
    final raw = error.toString().trim();
    if (raw.startsWith('Exception: ')) {
      return raw.substring('Exception: '.length).trim();
    }
    return raw.isEmpty ? 'Ocorreu um erro inesperado.' : raw;
  }

  String _digitsOnly(String value) => value.replaceAll(RegExp(r'\D'), '');

  String _initialsFrom(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'IN';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(currentInvestidorProfileProvider);
    final actionState = ref.watch(investidorActionControllerProvider);
    final nome = profileAsync.value?.nome.trim();
    final nomeExibicao =
        (nome != null && nome.isNotEmpty) ? nome : 'Investidor';

    return InvestidorThemeScope(
      child: Builder(
        builder: (themedContext) {
          final inv = themedContext.investidorTheme;
          final barFg = inv.isDark ? inv.inkPrimary : inv.heroInk;

          return InvestidorPortalShell(
            selectedIndex: 2,
            title: 'Meu Perfil',
            userName: nomeExibicao,
            sairButtonKey: const Key('perfil_sair_button'),
            leading: IconButton(
              key: const Key('perfil_voltar_button'),
              icon: Icon(Icons.arrow_back, color: barFg),
              tooltip: 'Voltar ao painel',
              onPressed: _voltarParaDashboard,
            ),
            onSignOut: _handleSignOut,
            body: SafeArea(
              top: false,
              child: profileAsync.when(
                loading: () => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: inv.accentPrimary),
                      const SizedBox(height: 12),
                      Text(
                        'Carregando seu perfil...',
                        style: TextStyle(color: inv.inkSecondary),
                      ),
                    ],
                  ),
                ),
                error: (error, _) => _buildFeedbackState(
                  context: themedContext,
                  icon: Icons.error_outline,
                  iconColor: inv.dangerInk,
                  title: 'Erro ao carregar perfil',
                  description: _cleanErrorMessage(error),
                  actionLabel: 'Tentar novamente',
                  onAction: () =>
                      ref.invalidate(currentInvestidorProfileProvider),
                ),
                data: (profile) {
                  if (profile == null) {
                    return _buildFeedbackState(
                      context: themedContext,
                      icon: Icons.person_off_outlined,
                      iconColor: inv.inkSecondary,
                      title: 'Perfil de investidor não encontrado.',
                      description:
                          'Não localizamos seu cadastro de investidor. Tente atualizar ou retornar ao painel.',
                      actionLabel: 'Atualizar',
                      onAction: () =>
                          ref.invalidate(currentInvestidorProfileProvider),
                    );
                  }

                  _syncControllersIfNeeded(profile);

                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 820),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildProfileHeroBanner(themedContext, profile),
                            const SizedBox(height: 18),
                            Form(
                              key: _perfilFormKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _buildDadosPessoaisSection(
                                    themedContext,
                                    profile,
                                  ),
                                  const SizedBox(height: 16),
                                  _buildDadosBancariosSection(
                                    themedContext,
                                    profile,
                                    isSaving: actionState.isLoading,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            _buildSegurancaSection(themedContext),
                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildProfileHeroBanner(
    BuildContext context,
    InvestidorProfile profile,
  ) {
    final inv = context.investidorTheme;
    return InvestidorAtmosphericBackdrop(
      borderRadius: BorderRadius.circular(inv.cardRadius),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(inv.cardRadius),
          border: Border.all(
            color: inv.isDark
                ? inv.borderAccent
                : Colors.white.withValues(alpha: 0.16),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: inv.accentPrimary.withValues(alpha: 0.18),
                shape: BoxShape.circle,
                border: Border.all(
                  color: inv.accentPrimary.withValues(alpha: 0.5),
                ),
              ),
              child: Text(
                _initialsFrom(profile.nome),
                style: TextStyle(
                  color: inv.heroInk,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profile.nome.isNotEmpty ? profile.nome : 'Investidor',
                    style: TextStyle(
                      color: inv.heroInk,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Conta de Investidor • Portal Patrimonial',
                    style: TextStyle(color: inv.heroMuted, fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDadosPessoaisSection(
    BuildContext context,
    InvestidorProfile profile,
  ) {
    final inv = context.investidorTheme;
    return _SectionCard(
      inv: inv,
      title: 'Dados Pessoais',
      trailing: _StatusBadge(status: profile.statusAprovacao, inv: inv),
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 560;
            final emailBox = _ReadOnlyField(
              label: 'E-mail',
              value: profile.email,
              inv: inv,
            );
            final cpfBox = _ReadOnlyField(
              label: 'CPF',
              value: profile.cpf.isEmpty ? 'Não informado' : profile.cpf,
              inv: inv,
            );

            if (isWide) {
              return Row(
                children: [
                  Expanded(flex: 3, child: emailBox),
                  const SizedBox(width: 12),
                  Expanded(flex: 2, child: cpfBox),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [emailBox, const SizedBox(height: 12), cpfBox],
            );
          },
        ),
        const SizedBox(height: 16),
        TextFormField(
          key: const Key('perfil_nome_field'),
          controller: _nomeController,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Nome completo',
            hintText: 'Seu nome completo',
          ),
          validator: (value) {
            final trimmed = value?.trim() ?? '';
            if (trimmed.isEmpty) {
              return 'Informe seu nome completo.';
            }
            if (trimmed.length < 3) {
              return 'O nome deve ter pelo menos 3 caracteres.';
            }
            if (trimmed.length > 200) {
              return 'O nome deve ter no máximo 200 caracteres.';
            }
            return null;
          },
        ),
        const SizedBox(height: 12),
        TextFormField(
          key: const Key('perfil_telefone_field'),
          controller: _telefoneController,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Telefone',
            hintText: '(11) 99999-9999',
          ),
          validator: (value) {
            final trimmed = value?.trim() ?? '';
            final digits = _digitsOnly(trimmed);
            if (digits.length < 10) {
              return 'Informe um telefone válido com DDD.';
            }
            if (trimmed.length > 30) {
              return 'O telefone deve ter no máximo 30 caracteres.';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildDadosBancariosSection(
    BuildContext context,
    InvestidorProfile profile, {
    required bool isSaving,
  }) {
    final inv = context.investidorTheme;
    return _SectionCard(
      inv: inv,
      title: 'Dados Bancários',
      subtitle: 'Conta utilizada para recebimento de rendimentos e resgates.',
      children: [
        TextFormField(
          key: const Key('perfil_banco_field'),
          controller: _bancoController,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Banco',
            hintText: 'Ex.: Banco do Brasil, Itaú',
          ),
          validator: (value) {
            final trimmed = value?.trim() ?? '';
            if (trimmed.isEmpty) {
              return 'Informe o banco.';
            }
            if (trimmed.length > 100) {
              return 'O banco deve ter no máximo 100 caracteres.';
            }
            return null;
          },
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 560;
            final agenciaField = TextFormField(
              key: const Key('perfil_agencia_field'),
              controller: _agenciaController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Agência',
                hintText: 'Ex.: 0001',
              ),
              validator: (value) {
                final trimmed = value?.trim() ?? '';
                if (trimmed.isEmpty) {
                  return 'Informe a agência.';
                }
                if (trimmed.length > 20) {
                  return 'A agência deve ter no máximo 20 caracteres.';
                }
                return null;
              },
            );
            final contaField = TextFormField(
              key: const Key('perfil_conta_field'),
              controller: _contaController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Conta',
                hintText: 'Ex.: 12345-6',
              ),
              validator: (value) {
                final trimmed = value?.trim() ?? '';
                if (trimmed.isEmpty) {
                  return 'Informe a conta.';
                }
                if (trimmed.length > 30) {
                  return 'A conta deve ter no máximo 30 caracteres.';
                }
                return null;
              },
            );

            if (isWide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: agenciaField),
                  const SizedBox(width: 12),
                  Expanded(child: contaField),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [agenciaField, const SizedBox(height: 12), contaField],
            );
          },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          key: const Key('perfil_tipo_conta_field'),
          initialValue: _tipoConta,
          dropdownColor: inv.surfaceElevated,
          decoration: const InputDecoration(labelText: 'Tipo de Conta'),
          items: const [
            DropdownMenuItem(value: 'corrente', child: Text('Conta Corrente')),
            DropdownMenuItem(value: 'poupanca', child: Text('Conta Poupança')),
          ],
          onChanged: (value) {
            if (value == null) return;
            setState(() => _tipoConta = value);
          },
        ),
        const SizedBox(height: 12),
        TextFormField(
          key: const Key('perfil_chave_pix_field'),
          controller: _chavePixController,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Chave PIX (opcional)',
            hintText: 'CPF, e-mail, telefone ou chave aleatória',
          ),
          validator: (value) {
            final trimmed = value?.trim() ?? '';
            if (trimmed.length > 140) {
              return 'A chave PIX deve ter no máximo 140 caracteres.';
            }
            return null;
          },
        ),
        const SizedBox(height: 12),
        TextFormField(
          key: const Key('perfil_titular_cpf_field'),
          controller: _titularCpfController,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(
            labelText: 'CPF do Titular',
            hintText: '000.000.000-00',
          ),
          validator: (value) {
            final trimmed = value?.trim() ?? '';
            if (trimmed.isEmpty) {
              return 'Informe o CPF do titular.';
            }
            if (_digitsOnly(trimmed).length != 11) {
              return 'Informe um CPF válido com 11 dígitos.';
            }
            return null;
          },
        ),
        const SizedBox(height: 18),
        SizedBox(
          height: 48,
          child: ElevatedButton(
            key: const Key('perfil_salvar_button'),
            onPressed: isSaving ? null : () => _salvarPerfil(profile),
            child: isSaving
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: inv.onAccent,
                    ),
                  )
                : const Text('Salvar Dados'),
          ),
        ),
      ],
    );
  }

  Widget _buildSegurancaSection(BuildContext context) {
    final inv = context.investidorTheme;
    return Form(
      key: _senhaFormKey,
      child: _SectionCard(
        inv: inv,
        title: 'Segurança',
        subtitle: 'Altere sua senha de acesso ao portal.',
        children: [
          TextFormField(
            key: const Key('perfil_senha_atual_field'),
            controller: _currentPasswordController,
            obscureText: _obscureCurrentPassword,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Senha atual',
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureCurrentPassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () => setState(
                  () => _obscureCurrentPassword = !_obscureCurrentPassword,
                ),
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Informe sua senha atual.';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const Key('perfil_nova_senha_field'),
            controller: _newPasswordController,
            obscureText: _obscureNewPassword,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Nova senha',
              hintText: 'Mínimo de 8 caracteres',
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureNewPassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () =>
                    setState(() => _obscureNewPassword = !_obscureNewPassword),
              ),
            ),
            validator: (value) {
              if (value == null || value.length < 8) {
                return 'A nova senha deve ter no mínimo 8 caracteres.';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const Key('perfil_confirmar_senha_field'),
            controller: _confirmPasswordController,
            obscureText: _obscureConfirmPassword,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: 'Confirmar nova senha',
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureConfirmPassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () => setState(
                  () => _obscureConfirmPassword = !_obscureConfirmPassword,
                ),
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Confirme a nova senha.';
              }
              if (value != _newPasswordController.text) {
                return 'As senhas não coincidem.';
              }
              return null;
            },
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 48,
            child: ElevatedButton(
              key: const Key('perfil_alterar_senha_button'),
              onPressed: _isChangingPassword ? null : _alterarSenha,
              child: _isChangingPassword
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: inv.onAccent,
                      ),
                    )
                  : const Text('Alterar Senha'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeedbackState({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String description,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    final inv = context.investidorTheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: inv.surfaceRaised,
              borderRadius: BorderRadius.circular(inv.cardRadius),
              border: Border.all(color: inv.borderHairline),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 48, color: iconColor),
                const SizedBox(height: 12),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: inv.inkPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  description,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: inv.inkSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(onPressed: onAction, child: Text(actionLabel)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final InvestidorThemeExtension inv;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final List<Widget> children;

  const _SectionCard({
    required this.inv,
    required this.title,
    this.subtitle,
    this.trailing,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: inv.surfaceRaised,
        borderRadius: BorderRadius.circular(inv.cardRadius),
        border: Border.all(color: inv.borderHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: textTheme.titleLarge?.copyWith(color: inv.inkPrimary),
                ),
              ),
              ?trailing,
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: textTheme.bodyMedium?.copyWith(color: inv.inkSecondary),
            ),
          ],
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }
}

class _ReadOnlyField extends StatelessWidget {
  final String label;
  final String value;
  final InvestidorThemeExtension inv;

  const _ReadOnlyField({
    required this.label,
    required this.value,
    required this.inv,
  });

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: inv.surfaceBase,
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: inv.borderHairline),
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      child: Text(
        value,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          color: inv.inkSecondary,
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final StatusAprovacao status;
  final InvestidorThemeExtension inv;

  const _StatusBadge({required this.status, required this.inv});

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (status) {
      StatusAprovacao.aprovado => (inv.positiveBg, inv.positiveInk),
      StatusAprovacao.pendente => (inv.warningBg, inv.warningInk),
      StatusAprovacao.bloqueado => (inv.dangerBg, inv.dangerInk),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: fg.withValues(alpha: 0.35)),
      ),
      child: Text(
        status.label,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: fg,
          fontSize: 12,
        ),
      ),
    );
  }
}
