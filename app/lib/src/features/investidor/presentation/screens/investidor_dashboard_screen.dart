import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../authentication/data/auth_repository.dart';
import '../../application/investidor_providers.dart';
import '../../domain/investidor_models.dart';
import '../theme/investidor_theme.dart';
import '../widgets/aporte_countdown_card.dart';
import '../widgets/investidor_portal_shell.dart';

/// Tela principal do Portal do Investidor com resumo patrimonial e lista de aportes.
class InvestidorDashboardScreen extends ConsumerWidget {
  const InvestidorDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentInvestidorProfileProvider);
    final aportesAsync = ref.watch(meusAportesProvider);
    final resumo = ref.watch(investidorResumoFinanceiroProvider);

    final nome = profileAsync.value?.nome.trim();
    final nomeExibicao =
        (nome != null && nome.isNotEmpty) ? nome : 'Investidor';

    return InvestidorThemeScope(
      child: Builder(
        builder: (themedContext) {
          final inv = themedContext.investidorTheme;
          final theme = Theme.of(themedContext);

          return InvestidorPortalShell(
            selectedIndex: 0,
            title: 'Meu Portal',
            userName: nomeExibicao,
            showImmersiveHeader: true,
            onSignOut: () => ref.read(authRepositoryProvider).signOut(),
            body: SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1200),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _PatrimonioHeroSection(
                          nome: nomeExibicao,
                          aportesAsync: aportesAsync,
                          resumo: resumo,
                          inv: inv,
                        ),
                        const SizedBox(height: 28),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Meus Aportes',
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: inv.inkPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (aportesAsync.value != null &&
                                aportesAsync.value!.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: inv.surfaceElevated,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: inv.borderHairline),
                                ),
                                child: Text(
                                  '${aportesAsync.value!.length} ${aportesAsync.value!.length == 1 ? 'aporte' : 'aportes'}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: inv.inkSecondary,
                                    fontWeight: FontWeight.w600,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        aportesAsync.when(
                          loading: () => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 32),
                            child: Center(
                              child: CircularProgressIndicator(
                                color: inv.accentPrimary,
                              ),
                            ),
                          ),
                          error: (error, _) => _ErrorStateCard(
                            message:
                                'Não foi possível carregar seus aportes no momento.',
                            inv: inv,
                          ),
                          data: (aportes) {
                            if (aportes.isEmpty) {
                              return _EmptyAportesCard(inv: inv);
                            }
                            return LayoutBuilder(
                              builder: (context, constraints) {
                                final isTwoCol = constraints.maxWidth >= 860;
                                if (!isTwoCol) {
                                  return Column(
                                    children: [
                                      for (var i = 0; i < aportes.length; i++) ...[
                                        if (i > 0) const SizedBox(height: 14),
                                        AporteCountdownCard(
                                          aporte: aportes[i],
                                          onTapLote: () => GoRouter.maybeOf(
                                            context,
                                          )?.go('/investidor/lote/${aportes[i].loteId}'),
                                        ),
                                      ],
                                    ],
                                  );
                                }
                                const spacing = 16.0;
                                final cardWidth =
                                    (constraints.maxWidth - spacing) / 2;
                                return Wrap(
                                  spacing: spacing,
                                  runSpacing: spacing,
                                  children: [
                                    for (final aporte in aportes)
                                      SizedBox(
                                        width: cardWidth,
                                        child: AporteCountdownCard(
                                          aporte: aporte,
                                          onTapLote: () => GoRouter.maybeOf(
                                            context,
                                          )?.go('/investidor/lote/${aporte.loteId}'),
                                        ),
                                      ),
                                  ],
                                );
                              },
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PatrimonioHeroSection extends StatelessWidget {
  final String nome;
  final AsyncValue<List<Aporte>> aportesAsync;
  final InvestidorResumoFinanceiro resumo;
  final InvestidorThemeExtension inv;

  const _PatrimonioHeroSection({
    required this.nome,
    required this.aportesAsync,
    required this.resumo,
    required this.inv,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    if (inv.isDark) {
      return InvestidorAtmosphericBackdrop(
        borderRadius: BorderRadius.circular(inv.cardRadius),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(inv.cardRadius),
            border: Border.all(color: inv.borderAccent),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 640;
                  final greeting = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PATRIMÔNIO SOB ACOMPANHAMENTO',
                        style: textTheme.bodySmall?.copyWith(
                          color: inv.accentPrimary,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.1,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Olá, $nome',
                        style: textTheme.displayMedium?.copyWith(
                          color: inv.heroInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Acompanhe seus aportes, prazos de vencimento e o andamento das obras.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: inv.heroMuted,
                        ),
                      ),
                    ],
                  );

                  final totalHighlight = Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: inv.surfaceElevated.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: inv.borderAccent),
                    ),
                    child: Column(
                      crossAxisAlignment: wide
                          ? CrossAxisAlignment.end
                          : CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Portfólio ativo',
                          style: textTheme.bodySmall?.copyWith(
                            color: inv.inkMuted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${resumo.aportesAtivosCount} ${resumo.aportesAtivosCount == 1 ? 'operação em andamento' : 'operações em andamento'}',
                          style: textTheme.titleMedium?.copyWith(
                            color: inv.accentPrimary,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  );

                  if (wide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(child: greeting),
                        const SizedBox(width: 24),
                        totalHighlight,
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      greeting,
                      const SizedBox(height: 16),
                      totalHighlight,
                    ],
                  );
                },
              ),
              const SizedBox(height: 18),
              _ResumoFinanceiroSection(
                aportesAsync: aportesAsync,
                resumo: resumo,
                inv: inv,
              ),
            ],
          ),
        ),
      );
    }

    // Modo Claro — Aurora Glass com cabeçalho safira e faixa de KPIs sobreposta
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InvestidorAtmosphericBackdrop(
          borderRadius: BorderRadius.circular(inv.cardRadius),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 42),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PORTAL PATRIMONIAL',
                  style: textTheme.bodySmall?.copyWith(
                    color: const Color(0xFF7DD3FC),
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Olá, $nome',
                  style: textTheme.displayMedium?.copyWith(
                    color: inv.heroInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Acompanhe seus aportes, prazos de vencimento e o andamento das obras.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: inv.heroMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
        Transform.translate(
          offset: const Offset(0, -24),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: _ResumoFinanceiroSection(
              aportesAsync: aportesAsync,
              resumo: resumo,
              inv: inv,
            ),
          ),
        ),
      ],
    );
  }
}

class _ResumoFinanceiroSection extends StatelessWidget {
  final AsyncValue<List<Aporte>> aportesAsync;
  final InvestidorResumoFinanceiro resumo;
  final InvestidorThemeExtension inv;

  const _ResumoFinanceiroSection({
    required this.aportesAsync,
    required this.resumo,
    required this.inv,
  });

  @override
  Widget build(BuildContext context) {
    if (aportesAsync.isLoading && !aportesAsync.hasValue) {
      return Container(
        key: const Key('resumo-loading-placeholder'),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: inv.surfaceRaised,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: inv.borderHairline),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: inv.accentPrimary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Carregando resumo financeiro...',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: inv.inkSecondary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (aportesAsync.hasError && !aportesAsync.hasValue) {
      return Container(
        key: const Key('resumo-error-state'),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: inv.surfaceRaised,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: inv.borderHairline),
        ),
        child: Row(
          children: [
            Icon(Icons.info_outline, size: 18, color: inv.inkSecondary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Resumo financeiro indisponível no momento.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: inv.inkSecondary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final currencyFormat = NumberFormat.currency(
      locale: 'pt_BR',
      symbol: r'R$',
    );
    final dateFormat = DateFormat('dd/MM/yyyy');

    final proximoVencimentoText = resumo.proximoVencimento != null
        ? dateFormat.format(resumo.proximoVencimento!)
        : 'Sem vencimentos ativos';

    final cards = [
      _ResumoCardData(
        title: 'Total Aportado Ativo',
        value: currencyFormat.format(resumo.totalAportadoAtivo),
        icon: Icons.savings_outlined,
        accentColor: inv.isDark ? inv.inkPrimary : inv.accentPrimary,
      ),
      _ResumoCardData(
        title: 'Lucro Estimado',
        value: currencyFormat.format(resumo.lucroEstimadoTotal),
        icon: Icons.trending_up,
        accentColor: inv.positiveInk,
      ),
      _ResumoCardData(
        title: 'Total a Receber',
        value: currencyFormat.format(resumo.totalAReceber),
        icon: Icons.account_balance_wallet_outlined,
        accentColor: inv.accentPrimary,
      ),
      _ResumoCardData(
        title: 'Próximo Vencimento',
        value: proximoVencimentoText,
        icon: Icons.event_available_outlined,
        accentColor: resumo.aportesVencendo30dCount > 0
            ? inv.warningInk
            : inv.inkSecondary,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 720 ? 4 : 2;
        const spacing = 12.0;
        final itemWidth =
            (constraints.maxWidth - (spacing * (columns - 1))) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final card in cards)
              SizedBox(
                width: itemWidth,
                child: _ResumoKpiCard(data: card, inv: inv),
              ),
          ],
        );
      },
    );
  }
}

class _ResumoCardData {
  final String title;
  final String value;
  final IconData icon;
  final Color accentColor;

  const _ResumoCardData({
    required this.title,
    required this.value,
    required this.icon,
    required this.accentColor,
  });
}

class _ResumoKpiCard extends StatelessWidget {
  final _ResumoCardData data;
  final InvestidorThemeExtension inv;

  const _ResumoKpiCard({required this.data, required this.inv});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: inv.isDark ? inv.surfaceElevated.withValues(alpha: 0.92) : inv.surfaceRaised,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: inv.borderHairline),
        boxShadow: inv.isDark
            ? null
            : [
                BoxShadow(
                  color: inv.inkPrimary.withValues(alpha: 0.05),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: data.accentColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(data.icon, size: 18, color: data.accentColor),
          ),
          const SizedBox(height: 10),
          Text(
            data.title,
            style: textTheme.bodySmall?.copyWith(color: inv.inkMuted),
          ),
          const SizedBox(height: 4),
          Text(
            data.value,
            style: textTheme.titleMedium?.copyWith(
              color: inv.inkPrimary,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyAportesCard extends StatelessWidget {
  final InvestidorThemeExtension inv;

  const _EmptyAportesCard({required this.inv});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: inv.surfaceRaised,
        borderRadius: BorderRadius.circular(inv.cardRadius),
        border: Border.all(color: inv.borderHairline),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: inv.surfaceElevated,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.account_balance_wallet_outlined,
              size: 36,
              color: inv.accentPrimary,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Nenhum aporte vinculado ainda',
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(
              color: inv.inkPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Assim que seu primeiro aporte for registrado pela construtora, você acompanhará aqui a contagem regressiva e a evolução da obra.',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(color: inv.inkSecondary),
          ),
        ],
      ),
    );
  }
}

class _ErrorStateCard extends StatelessWidget {
  final String message;
  final InvestidorThemeExtension inv;

  const _ErrorStateCard({required this.message, required this.inv});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: inv.dangerBg,
        borderRadius: BorderRadius.circular(inv.cardRadius),
        border: Border.all(color: inv.dangerInk.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: inv.dangerInk),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: textTheme.bodyMedium?.copyWith(color: inv.dangerInk),
            ),
          ),
        ],
      ),
    );
  }
}
