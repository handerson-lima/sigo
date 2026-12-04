import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../authentication/data/user_repository.dart';
import '../../../authentication/domain/app_user.dart';
import '../../application/investidor_providers.dart';
import '../../domain/investidor_models.dart';
import '../../routing/investidor_routes.dart';
import '../theme/investidor_theme.dart';
import '../widgets/investidor_portal_shell.dart';

/// Assinatura opcional para injeção da criação de conta em testes.
typedef InvestidorRegisterCallback =
    Future<String> Function({
      required String email,
      required String password,
      required String nome,
      required String construtoraId,
      required String cpf,
      required String telefone,
    });

/// Tela pública para cadastro de novos investidores no Portal do Investidor.
class InvestidorCadastroScreen extends ConsumerStatefulWidget {
  final String? initialConstrutoraId;
  final InvestidorRegisterCallback? onRegister;
  final Future<String> Function(String email, String password)? createAuthUser;
  final Future<void> Function()? rollbackAuthUser;

  const InvestidorCadastroScreen({
    super.key,
    this.initialConstrutoraId,
    this.onRegister,
    this.createAuthUser,
    this.rollbackAuthUser,
  });

  @override
  ConsumerState<InvestidorCadastroScreen> createState() =>
      _InvestidorCadastroScreenState();
}

class _InvestidorCadastroScreenState
    extends ConsumerState<InvestidorCadastroScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _construtoraController;
  final _nomeController = TextEditingController();
  final _cpfController = TextEditingController();
  final _telefoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _senhaController = TextEditingController();
  final _confirmarSenhaController = TextEditingController();

  bool _isSubmitting = false;
  bool _obscureSenha = true;
  bool _obscureConfirmarSenha = true;
  String? _selectedConstrutoraId;
  bool _usarCodigoManual = false;

  bool get _hasInitialConstrutora =>
      (widget.initialConstrutoraId?.trim().isNotEmpty ?? false);

  @override
  void initState() {
    super.initState();
    _construtoraController = TextEditingController(
      text: widget.initialConstrutoraId?.trim() ?? '',
    );
  }

  @override
  void dispose() {
    _construtoraController.dispose();
    _nomeController.dispose();
    _cpfController.dispose();
    _telefoneController.dispose();
    _emailController.dispose();
    _senhaController.dispose();
    _confirmarSenhaController.dispose();
    super.dispose();
  }

  String _extrairDigitos(String value) => value.replaceAll(RegExp(r'\D'), '');

  String _traduzirErroCadastro(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'email-already-in-use':
          return 'Este e-mail já está cadastrado.';
        case 'invalid-email':
          return 'E-mail inválido.';
        case 'weak-password':
          return 'A senha é muito fraca. Utilize pelo menos 8 caracteres.';
        case 'network-request-failed':
          return 'Sem conexão. Verifique sua internet e tente novamente.';
        default:
          return (error.message?.isNotEmpty ?? false)
              ? error.message!
              : 'Não foi possível concluir o cadastro.';
      }
    }
    return error.toString().replaceFirst('Exception: ', '');
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final construtoraId = _hasInitialConstrutora
        ? _construtoraController.text.trim()
        : (_usarCodigoManual
              ? _construtoraController.text.trim()
              : (_selectedConstrutoraId?.trim() ?? ''));
    if (construtoraId.isEmpty) return;

    final nome = _nomeController.text.trim();
    final cpf = _extrairDigitos(_cpfController.text);
    final telefone = _telefoneController.text.trim();
    final email = _emailController.text.trim().toLowerCase();
    final password = _senhaController.text;

    setState(() => _isSubmitting = true);

    try {
      if (widget.onRegister != null) {
        await widget.onRegister!(
          email: email,
          password: password,
          nome: nome,
          construtoraId: construtoraId,
          cpf: cpf,
          telefone: telefone,
        );
      } else {
        User? createdUser;
        final String uid;
        if (widget.createAuthUser != null) {
          uid = await widget.createAuthUser!(email, password);
        } else {
          final credential = await FirebaseAuth.instance
              .createUserWithEmailAndPassword(email: email, password: password);
          createdUser = credential.user;
          uid = createdUser?.uid ?? '';
        }

        if (uid.isEmpty) {
          throw Exception('Não foi possível obter o identificador do usuário.');
        }

        try {
          if (!mounted) return;
          final now = DateTime.now();
          await ref.read(userRepositoryProvider).createUser(
                AppUser(
                  id: uid,
                  email: email,
                  displayName: nome,
                  globalRole: 'investidor',
                  isActive: true,
                  createdAt: now,
                  updatedAt: now,
                ),
              );

          final profile = InvestidorProfile(
            uid: uid,
            nome: nome,
            email: email,
            cpf: cpf,
            telefone: telefone,
            statusAprovacao: StatusAprovacao.pendente,
            construtoraId: construtoraId,
            createdAt: now,
            updatedAt: now,
          );

          if (!mounted) return;
          final ok = await ref
              .read(investidorActionControllerProvider.notifier)
              .criarPerfilInvestidor(profile);
          if (!ok) {
            if (!mounted) return;
            final actionError =
                ref.read(investidorActionControllerProvider).error;
            throw actionError ??
                Exception('Erro ao salvar o perfil do investidor.');
          }
        } catch (_) {
          if (widget.rollbackAuthUser != null) {
            try {
              await widget.rollbackAuthUser!();
            } catch (_) {}
          } else if (createdUser != null) {
            try {
              await createdUser.delete();
            } catch (_) {}
          }
          if (widget.createAuthUser == null) {
            try {
              await FirebaseAuth.instance.signOut();
            } catch (_) {}
          }
          rethrow;
        }
      }

      if (!mounted) return;
      context.go(InvestidorPaths.aguardando);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_traduzirErroCadastro(error))),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Widget _buildConstrutoraFallbackBox({
    required InvestidorThemeExtension inv,
    required ThemeData theme,
    required String message,
    required bool isError,
  }) {
    final borderColor = isError
        ? inv.dangerInk.withValues(alpha: 0.45)
        : inv.borderHairline;
    final bgColor = isError ? inv.dangerBg : inv.surfaceElevated;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isError ? Icons.error_outline : Icons.info_outline,
                size: 20,
                color: isError ? inv.dangerInk : inv.inkSecondary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: isError ? inv.dangerInk : inv.inkPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              OutlinedButton.icon(
                key: const Key('btn-construtora-tentar-novamente'),
                onPressed: _isSubmitting
                    ? null
                    : () => ref.invalidate(construtorasPublicasProvider),
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Tentar novamente'),
              ),
              TextButton(
                key: const Key('btn-construtora-codigo-manual'),
                onPressed: _isSubmitting
                    ? null
                    : () => setState(() => _usarCodigoManual = true),
                child: const Text('Informar código manualmente'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildConstrutoraField(
    ThemeData theme,
    InvestidorThemeExtension inv,
  ) {
    final construtorasAsync = ref.watch(construtorasPublicasProvider);

    if (_hasInitialConstrutora) {
      final initialId = widget.initialConstrutoraId!.trim();
      final lista = construtorasAsync.value;
      ConstrutoraPublica? match;
      if (lista != null) {
        for (final c in lista) {
          if (c.id == initialId) {
            match = c;
            break;
          }
        }
      }
      final bannerText = match != null
          ? 'Construtora selecionada: ${match.nome}'
          : 'Convite vinculado à construtora';

      return Container(
        key: const Key('investidor-construtora-banner'),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: inv.infoBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: inv.infoInk.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Icon(Icons.business_outlined, color: inv.infoInk),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                bannerText,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: inv.inkPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (_usarCodigoManual) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            key: const Key('cadastro-construtora-field'),
            controller: _construtoraController,
            decoration: const InputDecoration(
              labelText: 'Código/ID da Construtora',
              prefixIcon: Icon(Icons.apartment_outlined),
            ),
            textInputAction: TextInputAction.next,
            validator: (value) {
              final trimmed = value?.trim() ?? '';
              if (trimmed.isEmpty) {
                return 'Informe o código da construtora';
              }
              if (trimmed.length > 128) {
                return 'O código da construtora deve ter no máximo 128 caracteres';
              }
              return null;
            },
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              key: const Key('btn-construtora-voltar-lista'),
              onPressed: _isSubmitting
                  ? null
                  : () => setState(() => _usarCodigoManual = false),
              child: const Text('Voltar para seleção por nome'),
            ),
          ),
        ],
      );
    }

    return construtorasAsync.when(
      data: (lista) {
        if (lista.isEmpty) {
          return _buildConstrutoraFallbackBox(
            inv: inv,
            theme: theme,
            message: 'Nenhuma construtora disponível no momento.',
            isError: false,
          );
        }
        return DropdownButtonFormField<String>(
          key: const Key('investidor-construtora-dropdown'),
          isExpanded: true,
          dropdownColor: inv.surfaceElevated,
          initialValue: lista.any((c) => c.id == _selectedConstrutoraId)
              ? _selectedConstrutoraId
              : null,
          decoration: const InputDecoration(
            labelText: 'Construtora',
            hintText: 'Selecione a construtora',
            prefixIcon: Icon(Icons.business_outlined),
          ),
          items: lista
              .map(
                (c) => DropdownMenuItem<String>(
                  value: c.id,
                  child: Text(c.nome, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: _isSubmitting
              ? null
              : (val) {
                  setState(() {
                    _selectedConstrutoraId = val;
                    _construtoraController.text = val ?? '';
                  });
                },
          validator: (val) {
            if (val == null || val.trim().isEmpty) {
              return 'Selecione a construtora.';
            }
            return null;
          },
        );
      },
      loading: () => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: inv.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: inv.borderHairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SizedBox(
                  height: 16,
                  width: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: inv.accentPrimary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Carregando construtoras...',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: inv.inkSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            TextButton(
              key: const Key('btn-construtora-codigo-manual'),
              onPressed: _isSubmitting
                  ? null
                  : () => setState(() => _usarCodigoManual = true),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Informar código manualmente'),
            ),
          ],
        ),
      ),
      error: (_, _) => _buildConstrutoraFallbackBox(
        inv: inv,
        theme: theme,
        message: 'Não foi possível carregar a lista de construtoras.',
        isError: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return InvestidorThemeScope(
      child: Builder(
        builder: (themedContext) {
          final theme = Theme.of(themedContext);
          final inv = themedContext.investidorTheme;
          final width = MediaQuery.sizeOf(themedContext).width;
          final isDesktop = width >= 900;

          return Scaffold(
            backgroundColor: inv.surfaceBase,
            body: isDesktop
                ? _buildDesktopLayout(themedContext, theme, inv)
                : _buildMobileLayout(themedContext, theme, inv),
          );
        },
      ),
    );
  }

  Widget _buildDesktopLayout(
    BuildContext context,
    ThemeData theme,
    InvestidorThemeExtension inv,
  ) {
    return Row(
      children: [
        Expanded(
          flex: 5,
          child: InvestidorAtmosphericBackdrop(
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 40,
                  vertical: 36,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: inv.accentPrimary.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Image.asset(
                            'assets/images/sigo_icon.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'SIGO • Investidor',
                          style: TextStyle(
                            color: inv.heroInk,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Abertura de conta no Portal do Investidor',
                          style: TextStyle(
                            color: inv.heroInk,
                            fontSize: 30,
                            height: 1.2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Após o envio, a construtora valida seu cadastro para liberar o acompanhamento dos aportes, contratos e evolução física das obras.',
                          style: TextStyle(
                            color: inv.heroMuted,
                            fontSize: 14,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 24),
                        _OnboardingStepPreview(
                          number: '1',
                          title: 'Preencha seus dados',
                          subtitle: 'Vínculo com a construtora e identificação.',
                          inv: inv,
                        ),
                        const SizedBox(height: 12),
                        _OnboardingStepPreview(
                          number: '2',
                          title: 'Validação cadastral',
                          subtitle: 'A equipe da construtora aprova seu acesso.',
                          inv: inv,
                        ),
                        const SizedBox(height: 12),
                        _OnboardingStepPreview(
                          number: '3',
                          title: 'Acesso completo',
                          subtitle: 'Aportes, documentos KYC e marcos de obra.',
                          inv: inv,
                        ),
                      ],
                    ),
                    Text(
                      'Ambiente patrimonial exclusivo • SIGO',
                      style: TextStyle(
                        color: inv.heroMuted.withValues(alpha: 0.78),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Expanded(
          flex: 7,
          child: Container(
            color: inv.surfaceRaised,
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 40,
                    vertical: 28,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 500),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Align(
                          alignment: Alignment.centerRight,
                          child: InvestidorThemeToggleButton(),
                        ),
                        const SizedBox(height: 16),
                        _buildFormBody(context, theme, inv),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMobileLayout(
    BuildContext context,
    ThemeData theme,
    InvestidorThemeExtension inv,
  ) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InvestidorAtmosphericBackdrop(
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 26,
                        color: inv.accentPrimary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Portal do Investidor',
                            style: TextStyle(
                              color: inv.heroInk,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Solicitação de acesso exclusivo',
                            style: TextStyle(
                              color: inv.heroMuted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const InvestidorThemeToggleButton(
                      onDarkHero: true,
                      compact: true,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -16),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 12),
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
              decoration: BoxDecoration(
                color: inv.surfaceRaised,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: inv.borderHairline),
              ),
              child: _buildFormBody(context, theme, inv),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormBody(
    BuildContext context,
    ThemeData theme,
    InvestidorThemeExtension inv,
  ) {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(
            Icons.account_balance_wallet_outlined,
            size: 40,
            color: inv.accentPrimary,
          ),
          const SizedBox(height: 10),
          Text(
            'Cadastro do Investidor',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge?.copyWith(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: inv.inkPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Preencha seus dados para solicitar acesso ao Portal do Investidor.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: inv.inkSecondary,
            ),
          ),
          const SizedBox(height: 22),
          _FormSectionLabel(
            step: '1',
            title: 'Vínculo e Identificação',
            inv: inv,
          ),
          const SizedBox(height: 12),
          _buildConstrutoraField(theme, inv),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('cadastro-nome-field'),
            controller: _nomeController,
            decoration: const InputDecoration(
              labelText: 'Nome Completo',
              prefixIcon: Icon(Icons.person_outline),
            ),
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            validator: (value) {
              final trimmed = value?.trim() ?? '';
              if (trimmed.isEmpty) {
                return 'Informe seu nome completo';
              }
              if (trimmed.length > 200) {
                return 'O nome deve ter no máximo 200 caracteres';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('cadastro-cpf-field'),
            controller: _cpfController,
            decoration: const InputDecoration(
              labelText: 'CPF',
              hintText: 'Somente 11 dígitos numéricos',
              prefixIcon: Icon(Icons.badge_outlined),
            ),
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.\-]')),
            ],
            textInputAction: TextInputAction.next,
            validator: (value) {
              final digits = _extrairDigitos(value ?? '');
              if (digits.length != 11) {
                return 'Informe um CPF válido com 11 dígitos numéricos';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('cadastro-telefone-field'),
            controller: _telefoneController,
            decoration: const InputDecoration(
              labelText: 'Telefone',
              hintText: '(11) 99999-9999',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            validator: (value) {
              final trimmed = value?.trim() ?? '';
              if (trimmed.isEmpty) {
                return 'Informe seu telefone';
              }
              if (trimmed.length > 30) {
                return 'O telefone deve ter no máximo 30 caracteres';
              }
              return null;
            },
          ),
          const SizedBox(height: 20),
          _FormSectionLabel(
            step: '2',
            title: 'Credenciais de Acesso',
            inv: inv,
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const Key('cadastro-email-field'),
            controller: _emailController,
            decoration: const InputDecoration(
              labelText: 'E-mail',
              prefixIcon: Icon(Icons.email_outlined),
            ),
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            validator: (value) {
              final email = value?.trim() ?? '';
              if (email.isEmpty) {
                return 'Informe seu e-mail';
              }
              if (!email.contains('@') || !email.contains('.')) {
                return 'Informe um e-mail válido';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('cadastro-senha-field'),
            controller: _senhaController,
            obscureText: _obscureSenha,
            decoration: InputDecoration(
              labelText: 'Senha',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                onPressed: () => setState(() => _obscureSenha = !_obscureSenha),
                icon: Icon(
                  _obscureSenha
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            textInputAction: TextInputAction.next,
            validator: (value) {
              if (value == null || value.length < 8) {
                return 'A senha deve ter no mínimo 8 caracteres';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('cadastro-confirmar-senha-field'),
            controller: _confirmarSenhaController,
            obscureText: _obscureConfirmarSenha,
            decoration: InputDecoration(
              labelText: 'Confirmar Senha',
              prefixIcon: const Icon(Icons.lock_reset_outlined),
              suffixIcon: IconButton(
                onPressed: () => setState(
                  () => _obscureConfirmarSenha = !_obscureConfirmarSenha,
                ),
                icon: Icon(
                  _obscureConfirmarSenha
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _isSubmitting ? null : _submit(),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Confirme sua senha';
              }
              if (value != _senhaController.text) {
                return 'As senhas não conferem';
              }
              return null;
            },
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 48,
            child: ElevatedButton(
              key: const Key('cadastro-submit-button'),
              onPressed: _isSubmitting ? null : _submit,
              child: _isSubmitting
                  ? SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: inv.onAccent,
                      ),
                    )
                  : const Text('Criar conta'),
            ),
          ),
          const SizedBox(height: 12),
          TextButton(
            key: const Key('cadastro-login-link'),
            onPressed: _isSubmitting ? null : () => context.go('/login'),
            child: const Text('Já tenho conta? Entrar'),
          ),
        ],
      ),
    );
  }
}

class _FormSectionLabel extends StatelessWidget {
  final String step;
  final String title;
  final InvestidorThemeExtension inv;

  const _FormSectionLabel({
    required this.step,
    required this.title,
    required this.inv,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: inv.accentPrimary.withValues(alpha: 0.16),
            shape: BoxShape.circle,
          ),
          child: Text(
            step,
            style: TextStyle(
              color: inv.accentPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            color: inv.inkPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _OnboardingStepPreview extends StatelessWidget {
  final String number;
  final String title;
  final String subtitle;
  final InvestidorThemeExtension inv;

  const _OnboardingStepPreview({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.inv,
  });

  @override
  Widget build(BuildContext context) {
    final accent = inv.isDark ? inv.accentPrimary : const Color(0xFF38BDF8);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.18),
            shape: BoxShape.circle,
            border: Border.all(color: accent.withValues(alpha: 0.45)),
          ),
          child: Text(
            number,
            style: TextStyle(
              color: accent,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: inv.heroInk,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(color: inv.heroMuted, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
