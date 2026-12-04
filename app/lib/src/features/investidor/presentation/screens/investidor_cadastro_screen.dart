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

/// Tela pública mobile-first para cadastro de novos investidores.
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
    required ThemeData theme,
    required String message,
    required bool isError,
  }) {
    final borderColor = isError
        ? theme.colorScheme.error.withValues(alpha: 0.45)
        : Colors.grey.shade300;
    final bgColor = isError
        ? theme.colorScheme.errorContainer.withValues(alpha: 0.2)
        : theme.colorScheme.surfaceContainerLowest;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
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
                color: isError ? theme.colorScheme.error : Colors.grey[700],
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: isError ? theme.colorScheme.error : Colors.grey[800],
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

  Widget _buildConstrutoraField(ThemeData theme) {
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
          color: theme.colorScheme.primaryContainer.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: theme.colorScheme.primary.withValues(alpha: 0.35),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.business_outlined,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                bannerText,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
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
              border: OutlineInputBorder(),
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
            theme: theme,
            message: 'Nenhuma construtora disponível no momento.',
            isError: false,
          );
        }
        return DropdownButtonFormField<String>(
          key: const Key('investidor-construtora-dropdown'),
          isExpanded: true,
          initialValue: lista.any((c) => c.id == _selectedConstrutoraId)
              ? _selectedConstrutoraId
              : null,
          decoration: const InputDecoration(
            labelText: 'Construtora',
            hintText: 'Selecione a construtora',
            border: OutlineInputBorder(),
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
          color: theme.colorScheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const SizedBox(
                  height: 16,
                  width: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Carregando construtoras...',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.grey[700],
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
        theme: theme,
        message: 'Não foi possível carregar a lista de construtoras.',
        isError: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Card(
                elevation: 2,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Icon(
                          Icons.account_balance_wallet_outlined,
                          size: 44,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Cadastro do Investidor',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Preencha seus dados para solicitar acesso ao Portal do Investidor.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 24),
                        _buildConstrutoraField(theme),
                        const SizedBox(height: 14),
                        TextFormField(
                          key: const Key('cadastro-nome-field'),
                          controller: _nomeController,
                          decoration: const InputDecoration(
                            labelText: 'Nome Completo',
                            border: OutlineInputBorder(),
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
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.badge_outlined),
                          ),
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9.\-]'),
                            ),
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
                            border: OutlineInputBorder(),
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
                        const SizedBox(height: 14),
                        TextFormField(
                          key: const Key('cadastro-email-field'),
                          controller: _emailController,
                          decoration: const InputDecoration(
                            labelText: 'E-mail',
                            border: OutlineInputBorder(),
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
                            border: const OutlineInputBorder(),
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              onPressed: () => setState(
                                () => _obscureSenha = !_obscureSenha,
                              ),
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
                            border: const OutlineInputBorder(),
                            prefixIcon: const Icon(Icons.lock_reset_outlined),
                            suffixIcon: IconButton(
                              onPressed: () => setState(
                                () => _obscureConfirmarSenha =
                                    !_obscureConfirmarSenha,
                              ),
                              icon: Icon(
                                _obscureConfirmarSenha
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) =>
                              _isSubmitting ? null : _submit(),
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
                            style: ElevatedButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: _isSubmitting
                                ? const SizedBox(
                                    height: 22,
                                    width: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text('Criar conta'),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          key: const Key('cadastro-login-link'),
                          onPressed: _isSubmitting
                              ? null
                              : () => context.go('/login'),
                          child: const Text('Já tenho conta? Entrar'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
