import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../investidor/presentation/theme/investidor_theme.dart';
import '../../investidor/presentation/widgets/investidor_portal_shell.dart';
import '../../investidor/routing/investidor_routes.dart';
import 'login_controller.dart';

/// Perfil de acesso selecionado na tela de login unificada.
enum LoginPortalMode { investidor, construtora }

class LoginScreen extends ConsumerStatefulWidget {
  final LoginPortalMode initialMode;

  const LoginScreen({
    super.key,
    this.initialMode = LoginPortalMode.investidor,
  });

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  late LoginPortalMode _mode;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
  }

  @override
  void didUpdateWidget(covariant LoginScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialMode != widget.initialMode) {
      _mode = widget.initialMode;
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      ref
          .read(loginControllerProvider.notifier)
          .signIn(_emailController.text.trim(), _passwordController.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<void>>(loginControllerProvider, (_, next) {
      if (next.hasError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(next.error.toString())),
        );
      }
    });

    final state = ref.watch(loginControllerProvider);

    return InvestidorThemeScope(
      child: Builder(
        builder: (themedContext) {
          final inv = themedContext.investidorTheme;
          final width = MediaQuery.sizeOf(themedContext).width;
          final isDesktop = width >= 900;

          return Scaffold(
            backgroundColor: inv.surfaceBase,
            body: isDesktop
                ? _buildDesktopLayout(themedContext, inv, state)
                : _buildMobileLayout(themedContext, inv, state),
          );
        },
      ),
    );
  }

  Widget _buildDesktopLayout(
    BuildContext context,
    InvestidorThemeExtension inv,
    AsyncValue<void> state,
  ) {
    final isInvestidor = _mode == LoginPortalMode.investidor;

    return Row(
      children: [
        Expanded(
          flex: 7,
          child: InvestidorAtmosphericBackdrop(
            child: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 48,
                      vertical: 36,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight - 72,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              _BrandMark(inv: inv),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'SIGO',
                                      style: TextStyle(
                                        color: inv.heroInk,
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 2.2,
                                      ),
                                    ),
                                    Text(
                                      'Sistema Inteligente de Gestão de Obras',
                                      style: TextStyle(
                                        color: inv.heroMuted,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              _HeroModeBadge(
                                label: isInvestidor
                                    ? 'Portal do Investidor'
                                    : 'Ambiente Construtora',
                                inv: inv,
                              ),
                            ],
                          ),
                          const SizedBox(height: 36),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 560),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isInvestidor
                                      ? 'Acompanhe seu patrimônio imobiliário com clareza fiduciária.'
                                      : 'Gestão inteligente de obras, custos e investidores em um só lugar.',
                                  style: TextStyle(
                                    color: inv.heroInk,
                                    fontSize: 34,
                                    height: 1.18,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  isInvestidor
                                      ? 'Visualize a evolução física de cada lote, marcos validados pela engenharia, contratos e projeção de retorno em tempo real.'
                                      : 'Acesse o painel operacional da construtora, aprovações cadastrais, compras e apropriação de campo.',
                                  style: TextStyle(
                                    color: inv.heroMuted,
                                    fontSize: 15,
                                    height: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 28),
                                for (final item in _showcaseHighlights(isInvestidor)) ...[
                                  _HighlightItem(
                                    title: item.title,
                                    description: item.description,
                                    inv: inv,
                                  ),
                                  const SizedBox(height: 14),
                                ],
                                const SizedBox(height: 12),
                                _PreviewPatrimonialCard(
                                  inv: inv,
                                  isInvestidor: isInvestidor,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            isInvestidor
                                ? 'Ambiente patrimonial exclusivo • Transparência em tempo real'
                                : 'Operação offline-first integrada ao canteiro e escritório',
                            style: TextStyle(
                              color: inv.heroMuted.withValues(alpha: 0.78),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        Expanded(
          flex: 5,
          child: Container(
            color: inv.surfaceRaised,
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 40,
                    vertical: 32,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Align(
                          alignment: Alignment.centerRight,
                          child: InvestidorThemeToggleButton(),
                        ),
                        const SizedBox(height: 24),
                        _buildFormContent(context, inv, state),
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
    InvestidorThemeExtension inv,
    AsyncValue<void> state,
  ) {
    final isInvestidor = _mode == LoginPortalMode.investidor;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InvestidorAtmosphericBackdrop(
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 34),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _BrandMark(inv: inv, size: 42),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'SIGO',
                                style: TextStyle(
                                  color: inv.heroInk,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.8,
                                ),
                              ),
                              Text(
                                'Sistema Inteligente de Gestão de Obras',
                                style: TextStyle(
                                  color: inv.heroMuted,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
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
                    const SizedBox(height: 20),
                    Text(
                      isInvestidor
                          ? 'Acompanhe seus aportes e obras em tempo real.'
                          : 'Gestão inteligente de obras, custos e equipe.',
                      style: TextStyle(
                        color: inv.heroInk,
                        fontSize: 22,
                        height: 1.24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -18),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 12),
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              decoration: BoxDecoration(
                color: inv.surfaceRaised,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: inv.borderHairline),
              ),
              child: _buildFormContent(context, inv, state),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormContent(
    BuildContext context,
    InvestidorThemeExtension inv,
    AsyncValue<void> state,
  ) {
    final isInvestidor = _mode == LoginPortalMode.investidor;

    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: inv.surfaceElevated,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: inv.borderHairline),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _ModeSwitchSegment(
                    key: const Key('login-mode-investidor'),
                    label: 'Sou Investidor',
                    selected: isInvestidor,
                    inv: inv,
                    onTap: state.isLoading
                        ? null
                        : () => setState(() => _mode = LoginPortalMode.investidor),
                  ),
                ),
                Expanded(
                  child: _ModeSwitchSegment(
                    key: const Key('login-mode-construtora'),
                    label: 'Equipe / Construtora',
                    selected: !isInvestidor,
                    inv: inv,
                    onTap: state.isLoading
                        ? null
                        : () => setState(() => _mode = LoginPortalMode.construtora),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text(
            isInvestidor ? 'Acesse sua carteira' : 'Acesso operacional',
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
              color: inv.inkPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isInvestidor
                ? 'Entre com suas credenciais do Portal do Investidor.'
                : 'Entre com sua conta corporativa do SIGO.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: inv.inkSecondary,
            ),
          ),
          const SizedBox(height: 24),
          TextFormField(
            controller: _emailController,
            decoration: const InputDecoration(
              labelText: 'E-mail',
              prefixIcon: Icon(Icons.email_outlined),
            ),
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            validator: (value) =>
                value == null || value.isEmpty ? 'Campo obrigatório' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _passwordController,
            decoration: InputDecoration(
              labelText: 'Senha',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                key: const Key('login-toggle-password'),
                tooltip: _obscurePassword ? 'Mostrar senha' : 'Ocultar senha',
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => state.isLoading ? null : _submit(),
            validator: (value) =>
                value == null || value.isEmpty ? 'Campo obrigatório' : null,
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 50,
            child: ElevatedButton(
              key: const Key('login-submit-button'),
              onPressed: state.isLoading ? null : _submit,
              child: state.isLoading
                  ? SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: inv.onAccent,
                      ),
                    )
                  : const Text('Entrar'),
            ),
          ),
          if (isInvestidor) ...[
            const SizedBox(height: 14),
            OutlinedButton(
              key: const Key('login-investidor-cadastro-button'),
              onPressed: state.isLoading
                  ? null
                  : () => context.go(InvestidorPaths.cadastro),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: inv.borderAccent),
                foregroundColor: inv.accentPrimary,
                minimumSize: const Size(48, 46),
              ),
              child: const Text('Sou investidor? Criar conta'),
            ),
          ] else ...[
            const SizedBox(height: 14),
            Text(
              'Acesso destinado a administradores, gestores e equipe técnica cadastrada na construtora.',
              textAlign: TextAlign.center,
              style: TextStyle(color: inv.inkMuted, fontSize: 12),
            ),
          ],
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.verified_user_outlined, size: 15, color: inv.inkMuted),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Acesso protegido por autenticação Firebase',
                  style: TextStyle(color: inv.inkMuted, fontSize: 12),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<({String title, String description})> _showcaseHighlights(
    bool isInvestidor,
  ) {
    if (isInvestidor) {
      return const [
        (
          title: 'Evolução física auditada em tempo real',
          description: 'Etapas concluídas e marcos publicados diretamente do canteiro.',
        ),
        (
          title: 'Previsibilidade financeira e prazos',
          description: 'Contagem regressiva de vencimentos, taxa contratada e lucro projetado.',
        ),
        (
          title: 'Cofre documental & KYC centralizados',
          description: 'Contratos assinados e validação cadastral em ambiente exclusivo.',
        ),
      ];
    }
    return const [
      (
        title: 'Controle de loteamentos, quadras e lotes',
        description: 'Acompanhamento físico, etapas construtivas e vistorias de campo.',
      ),
      (
        title: 'Gestão completa de aportes e investidores',
        description: 'Aprovação cadastral, revisão KYC e renovação ou liquidação.',
      ),
      (
        title: 'Arquitetura offline-first resiliente',
        description: 'Operação contínua entre campo e escritório com fila de sincronização.',
      ),
    ];
  }
}

class _BrandMark extends StatelessWidget {
  final InvestidorThemeExtension inv;
  final double size;

  const _BrandMark({required this.inv, this.size = 48});

  @override
  Widget build(BuildContext context) {
    final accent = inv.isDark ? inv.accentPrimary : const Color(0xFF38BDF8);
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.45)),
      ),
      child: Image.asset(
        'assets/images/sigo_icon.png',
        fit: BoxFit.contain,
      ),
    );
  }
}

class _HeroModeBadge extends StatelessWidget {
  final String label;
  final InvestidorThemeExtension inv;

  const _HeroModeBadge({required this.label, required this.inv});

  @override
  Widget build(BuildContext context) {
    final accent = inv.isDark ? inv.accentSecondary : const Color(0xFF7DD3FC);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: accent,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _HighlightItem extends StatelessWidget {
  final String title;
  final String description;
  final InvestidorThemeExtension inv;

  const _HighlightItem({
    required this.title,
    required this.description,
    required this.inv,
  });

  @override
  Widget build(BuildContext context) {
    final accent = inv.isDark ? inv.accentPrimary : const Color(0xFF38BDF8);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 2),
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.18),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.check, size: 14, color: accent),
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
              const SizedBox(height: 2),
              Text(
                description,
                style: TextStyle(
                  color: inv.heroMuted,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PreviewPatrimonialCard extends StatelessWidget {
  final InvestidorThemeExtension inv;
  final bool isInvestidor;

  const _PreviewPatrimonialCard({
    required this.inv,
    required this.isInvestidor,
  });

  @override
  Widget build(BuildContext context) {
    final positive = inv.isDark ? inv.positiveInk : const Color(0xFF6EE7B7);
    final accent = inv.isDark ? inv.accentPrimary : const Color(0xFF38BDF8);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: inv.isDark ? 0.05 : 0.09),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: (inv.isDark ? inv.accentPrimary : Colors.white)
              .withValues(alpha: 0.24),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isInvestidor
                    ? 'Visão consolidada do portal'
                    : 'Ecossistema SIGO integrado',
                style: TextStyle(
                  color: inv.heroMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: positive.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  isInvestidor ? 'Auditado' : 'Tempo real',
                  style: TextStyle(
                    color: positive,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            isInvestidor
                ? 'Aportes • Contratos • Marcos de Obra'
                : 'Obras • Compras • RH • Investidores',
            style: TextStyle(
              color: inv.heroInk,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: isInvestidor ? 0.68 : 0.85,
              minHeight: 6,
              backgroundColor: Colors.white.withValues(alpha: 0.14),
              valueColor: AlwaysStoppedAnimation<Color>(accent),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeSwitchSegment extends StatelessWidget {
  final String label;
  final bool selected;
  final InvestidorThemeExtension inv;
  final VoidCallback? onTap;

  const _ModeSwitchSegment({
    super.key,
    required this.label,
    required this.selected,
    required this.inv,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? inv.surfaceRaised : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: selected ? Border.all(color: inv.borderHairline) : null,
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? inv.inkPrimary : inv.inkMuted,
          ),
        ),
      ),
    );
  }
}
