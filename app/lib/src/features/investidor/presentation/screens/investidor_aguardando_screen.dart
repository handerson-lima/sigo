import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../authentication/data/auth_repository.dart';
import '../../application/investidor_providers.dart';
import '../../domain/investidor_models.dart';
import '../theme/investidor_theme.dart';
import '../widgets/investidor_portal_shell.dart';

/// Tela de espera/bloqueio exibida ao investidor antes da aprovação cadastral.
class InvestidorAguardandoScreen extends ConsumerWidget {
  const InvestidorAguardandoScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentInvestidorProfileProvider);

    return InvestidorThemeScope(
      child: Builder(
        builder: (themedContext) {
          final inv = themedContext.investidorTheme;
          return Scaffold(
            backgroundColor: inv.surfaceBase,
            body: InvestidorAtmosphericBackdrop(
              child: SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: inv.accentPrimary.withValues(alpha: 0.45),
                              ),
                            ),
                            child: Image.asset(
                              'assets/images/sigo_icon.png',
                              fit: BoxFit.contain,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'SIGO • Portal do Investidor',
                              style: TextStyle(
                                color: inv.heroInk,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const InvestidorThemeToggleButton(onDarkHero: true),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(20),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 480),
                            child: Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: inv.surfaceRaised,
                                borderRadius: BorderRadius.circular(
                                  inv.cardRadius,
                                ),
                                border: Border.all(color: inv.borderHairline),
                              ),
                              child: profileAsync.when(
                                loading: () => Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 32,
                                  ),
                                  child: Center(
                                    child: CircularProgressIndicator(
                                      color: inv.accentPrimary,
                                    ),
                                  ),
                                ),
                                error: (error, _) => Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Icon(
                                      Icons.error_outline,
                                      size: 48,
                                      color: inv.dangerInk,
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'Erro ao carregar seu cadastro',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: inv.inkPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      error.toString(),
                                      textAlign: TextAlign.center,
                                      style: TextStyle(color: inv.inkSecondary),
                                    ),
                                    const SizedBox(height: 24),
                                    _AguardandoActions(ref: ref),
                                  ],
                                ),
                                data: (profile) => _AguardandoContent(
                                  profile: profile,
                                  ref: ref,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AguardandoContent extends StatelessWidget {
  final InvestidorProfile? profile;
  final WidgetRef ref;

  const _AguardandoContent({required this.profile, required this.ref});

  @override
  Widget build(BuildContext context) {
    final inv = context.investidorTheme;
    final isBloqueado = profile?.statusAprovacao == StatusAprovacao.bloqueado;
    final statusIcon =
        isBloqueado ? Icons.block_outlined : Icons.hourglass_top_rounded;
    final statusColor = isBloqueado ? inv.dangerInk : inv.warningInk;
    final statusBg = isBloqueado ? inv.dangerBg : inv.warningBg;
    final statusTitle = isBloqueado
        ? 'Acesso bloqueado — entre em contato com a administração'
        : 'Cadastro em análise — sua conta aguarda aprovação da construtora';

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: statusBg,
              shape: BoxShape.circle,
              border: Border.all(color: statusColor.withValues(alpha: 0.35)),
            ),
            child: Icon(statusIcon, size: 34, color: statusColor),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          statusTitle,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: inv.inkPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          isBloqueado
              ? 'Seu perfil encontra-se bloqueado no Portal do Investidor.'
              : 'Assim que a construtora aprovar seu cadastro, você terá acesso completo aos seus aportes.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: inv.inkSecondary),
        ),
        if (!isBloqueado) ...[
          const SizedBox(height: 18),
          _OnboardingStepper(inv: inv),
        ],
        if (profile != null) ...[
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: inv.isDark ? inv.surfaceElevated : inv.surfaceBase,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: inv.borderHairline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (profile!.nome.isNotEmpty)
                  _InfoRow(label: 'Nome', value: profile!.nome),
                if (profile!.email.isNotEmpty)
                  _InfoRow(label: 'E-mail', value: profile!.email),
                if (profile!.cpf.isNotEmpty)
                  _InfoRow(label: 'CPF', value: profile!.cpf),
                if (profile!.construtoraId.isNotEmpty)
                  _InfoRow(
                    label: 'Construtora',
                    value: profile!.construtoraId,
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 24),
        _AguardandoActions(ref: ref),
      ],
    );
  }
}

class _OnboardingStepper extends StatelessWidget {
  final InvestidorThemeExtension inv;

  const _OnboardingStepper({required this.inv});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: inv.isDark ? inv.surfaceElevated : inv.surfaceBase,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: inv.borderHairline),
      ),
      child: Row(
        children: [
          Expanded(
            child: _StepNode(
              label: 'Conta criada',
              done: true,
              active: false,
              inv: inv,
            ),
          ),
          Expanded(
            child: _StepNode(
              label: 'Em análise',
              done: false,
              active: true,
              inv: inv,
            ),
          ),
          Expanded(
            child: _StepNode(
              label: 'Liberado',
              done: false,
              active: false,
              inv: inv,
            ),
          ),
        ],
      ),
    );
  }
}

class _StepNode extends StatelessWidget {
  final String label;
  final bool done;
  final bool active;
  final InvestidorThemeExtension inv;

  const _StepNode({
    required this.label,
    required this.done,
    required this.active,
    required this.inv,
  });

  @override
  Widget build(BuildContext context) {
    final bg = done
        ? inv.positiveBg
        : (active ? inv.warningBg : inv.surfaceRaised);
    final fg = done
        ? inv.positiveInk
        : (active ? inv.warningInk : inv.inkMuted);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: bg,
            shape: BoxShape.circle,
            border: Border.all(color: fg.withValues(alpha: 0.45)),
          ),
          child: Icon(
            done
                ? Icons.check
                : (active ? Icons.schedule : Icons.lock_open_outlined),
            size: 14,
            color: fg,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11,
            fontWeight: (done || active) ? FontWeight.w700 : FontWeight.w500,
            color: (done || active) ? inv.inkPrimary : inv.inkMuted,
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final inv = context.investidorTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              '$label:',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: inv.inkMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(fontSize: 13, color: inv.inkPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

class _AguardandoActions extends StatelessWidget {
  final WidgetRef ref;

  const _AguardandoActions({required this.ref});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 46,
          child: ElevatedButton.icon(
            key: const Key('aguardando-verificar-button'),
            onPressed: () => ref.invalidate(currentInvestidorProfileProvider),
            icon: const Icon(Icons.refresh),
            label: const Text('Verificar aprovação'),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 44,
          child: OutlinedButton.icon(
            key: const Key('aguardando-sair-button'),
            onPressed: () => ref.read(authRepositoryProvider).signOut(),
            icon: const Icon(Icons.logout),
            label: const Text('Sair'),
          ),
        ),
      ],
    );
  }
}
