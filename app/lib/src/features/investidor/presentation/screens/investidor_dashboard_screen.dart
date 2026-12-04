import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../design_system/sigo_theme.dart';
import '../../../authentication/data/auth_repository.dart';
import '../../application/investidor_providers.dart';
import '../../domain/investidor_models.dart';
import '../widgets/aporte_countdown_card.dart';

/// Tela principal do Portal do Investidor com resumo financeiro e lista de aportes.
class InvestidorDashboardScreen extends ConsumerWidget {
  const InvestidorDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final sigo = theme.extension<SigoThemeExtension>() ?? SigoTheme.extension;
    final profileAsync = ref.watch(currentInvestidorProfileProvider);
    final aportesAsync = ref.watch(meusAportesProvider);
    final resumo = ref.watch(investidorResumoFinanceiroProvider);

    final nome = profileAsync.value?.nome.trim();
    final nomeExibicao =
        (nome != null && nome.isNotEmpty) ? nome : 'Investidor';

    return Scaffold(
      backgroundColor: sigo.surfaceBase,
      appBar: AppBar(
        title: const Text('Meu Portal'),
        backgroundColor: sigo.headerStart,
        foregroundColor: sigo.sidebarInk,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Sair',
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authRepositoryProvider).signOut(),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            _GreetingHeader(nome: nomeExibicao, sigo: sigo),
            const SizedBox(height: 16),
            _ResumoFinanceiroSection(
              aportesAsync: aportesAsync,
              resumo: resumo,
              sigo: sigo,
            ),
            const SizedBox(height: 24),
            Text(
              'Meus Aportes',
              style: theme.textTheme.titleLarge?.copyWith(
                color: sigo.inkPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            aportesAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, _) => _ErrorStateCard(
                message: 'Não foi possível carregar seus aportes no momento.',
                sigo: sigo,
              ),
              data: (aportes) {
                if (aportes.isEmpty) {
                  return _EmptyAportesCard(sigo: sigo);
                }
                return Column(
                  children: [
                    for (var i = 0; i < aportes.length; i++) ...[
                      if (i > 0) const SizedBox(height: 12),
                      AporteCountdownCard(
                        aporte: aportes[i],
                        onTapLote: () => GoRouter.maybeOf(
                          context,
                        )?.go('/investidor/lote/${aportes[i].loteId}'),
                      ),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        onDestinationSelected: (index) {
          final router = GoRouter.maybeOf(context);
          if (router == null) return;
          switch (index) {
            case 0:
              router.go('/investidor/dashboard');
            case 1:
              router.go('/investidor/documentos');
            case 2:
              router.go('/investidor/perfil');
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Início',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder),
            label: 'Documentos',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}

class _GreetingHeader extends StatelessWidget {
  final String nome;
  final SigoThemeExtension sigo;

  const _GreetingHeader({required this.nome, required this.sigo});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [sigo.headerStart, sigo.headerEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Olá, $nome',
            style: textTheme.displaySmall?.copyWith(
              color: sigo.sidebarInk,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Acompanhe seus aportes, prazos de vencimento e o andamento das obras.',
            style: textTheme.bodyMedium?.copyWith(color: sigo.sidebarMuted),
          ),
        ],
      ),
    );
  }
}

class _ResumoFinanceiroSection extends StatelessWidget {
  final AsyncValue<List<Aporte>> aportesAsync;
  final InvestidorResumoFinanceiro resumo;
  final SigoThemeExtension sigo;

  const _ResumoFinanceiroSection({
    required this.aportesAsync,
    required this.resumo,
    required this.sigo,
  });

  @override
  Widget build(BuildContext context) {
    if (aportesAsync.isLoading && !aportesAsync.hasValue) {
      return Container(
        key: const Key('resumo-loading-placeholder'),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: sigo.surfaceRaised,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: sigo.borderHairline),
        ),
        child: Row(
          children: [
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Carregando resumo financeiro...',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: sigo.inkSecondary),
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
          color: sigo.surfaceRaised,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: sigo.borderHairline),
        ),
        child: Row(
          children: [
            Icon(Icons.info_outline, size: 18, color: sigo.inkSecondary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Resumo financeiro indisponível no momento.',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: sigo.inkSecondary),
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

    final proximoVencimentoText =
        resumo.proximoVencimento != null
            ? dateFormat.format(resumo.proximoVencimento!)
            : 'Sem vencimentos ativos';

    final cards = [
      _ResumoCardData(
        title: 'Total Aportado Ativo',
        value: currencyFormat.format(resumo.totalAportadoAtivo),
        icon: Icons.savings_outlined,
        accentColor: sigo.actionBlue,
      ),
      _ResumoCardData(
        title: 'Lucro Estimado',
        value: currencyFormat.format(resumo.lucroEstimadoTotal),
        icon: Icons.trending_up,
        accentColor: sigo.lotOnTimeInk,
      ),
      _ResumoCardData(
        title: 'Total a Receber',
        value: currencyFormat.format(resumo.totalAReceber),
        icon: Icons.account_balance_wallet_outlined,
        accentColor: sigo.headerStart,
      ),
      _ResumoCardData(
        title: 'Próximo Vencimento',
        value: proximoVencimentoText,
        icon: Icons.event_available_outlined,
        accentColor:
            resumo.aportesVencendo30dCount > 0
                ? sigo.lotPausedInk
                : sigo.inkSecondary,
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
                child: _ResumoKpiCard(data: card, sigo: sigo),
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
  final SigoThemeExtension sigo;

  const _ResumoKpiCard({required this.data, required this.sigo});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: sigo.surfaceRaised,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: sigo.borderHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(data.icon, size: 20, color: data.accentColor),
          const SizedBox(height: 8),
          Text(
            data.title,
            style: textTheme.bodySmall?.copyWith(color: sigo.inkSecondary),
          ),
          const SizedBox(height: 4),
          Text(
            data.value,
            style: textTheme.titleMedium?.copyWith(
              color: sigo.inkPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyAportesCard extends StatelessWidget {
  final SigoThemeExtension sigo;

  const _EmptyAportesCard({required this.sigo});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: sigo.surfaceRaised,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: sigo.borderHairline),
      ),
      child: Column(
        children: [
          Icon(
            Icons.account_balance_wallet_outlined,
            size: 40,
            color: sigo.inkDisabled,
          ),
          const SizedBox(height: 12),
          Text(
            'Nenhum aporte vinculado ainda',
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(
              color: sigo.inkPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Assim que seu primeiro aporte for registrado pela construtora, você acompanhará aqui a contagem regressiva e a evolução da obra.',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(color: sigo.inkSecondary),
          ),
        ],
      ),
    );
  }
}

class _ErrorStateCard extends StatelessWidget {
  final String message;
  final SigoThemeExtension sigo;

  const _ErrorStateCard({required this.message, required this.sigo});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: sigo.lotDelayedBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: sigo.danger.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: sigo.lotDelayedInk),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: textTheme.bodyMedium?.copyWith(color: sigo.lotDelayedInk),
            ),
          ),
        ],
      ),
    );
  }
}
