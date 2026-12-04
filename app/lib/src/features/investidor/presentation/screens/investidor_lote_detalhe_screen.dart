import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../etapas/domain/etapa.dart';
import '../../../lotes/domain/lote.dart';
import '../../application/investidor_providers.dart';
import '../../domain/investidor_models.dart';
import '../theme/investidor_theme.dart';
import '../widgets/investidor_portal_shell.dart';

/// Tela de acompanhamento físico e timeline de marcos de um lote no Portal do Investidor.
class InvestidorLoteDetalheScreen extends ConsumerWidget {
  final String loteId;

  const InvestidorLoteDetalheScreen({
    super.key,
    required this.loteId,
  });

  Future<void> _voltar(BuildContext context) async {
    final popped = await Navigator.of(context).maybePop();
    if (!popped && context.mounted) {
      GoRouter.maybeOf(context)?.go('/investidor/dashboard');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loteAsync = ref.watch(loteInvestidorProvider(loteId));

    return InvestidorThemeScope(
      child: Builder(
        builder: (themedContext) {
          final inv = themedContext.investidorTheme;
          final barBg = inv.isDark ? inv.surfaceBase : inv.heroStart;
          final barFg = inv.isDark ? inv.inkPrimary : inv.heroInk;

          return Scaffold(
            backgroundColor: inv.surfaceBase,
            appBar: AppBar(
              title: const Text('Acompanhamento da Obra'),
              backgroundColor: barBg,
              foregroundColor: barFg,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                tooltip: 'Voltar',
                onPressed: () => _voltar(themedContext),
              ),
              actions: [
                InvestidorThemeToggleButton(
                  onDarkHero: !inv.isDark,
                  compact: true,
                ),
                const SizedBox(width: 8),
              ],
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(1),
                child: Container(
                  height: 1,
                  color: inv.isDark
                      ? inv.borderHairline
                      : Colors.white.withValues(alpha: 0.12),
                ),
              ),
            ),
            body: loteAsync.when(
              loading: () => Center(
                child: CircularProgressIndicator(color: inv.accentPrimary),
              ),
              error: (error, _) => _EstadoMensagem(
                icon: Icons.error_outline,
                iconColor: inv.dangerInk,
                titulo: 'Não foi possível carregar o lote',
                descricao:
                    'Ocorreu um erro ao buscar os dados da obra. Tente novamente.',
                acaoLabel: 'Tentar novamente',
                onAcao: () => ref.invalidate(loteInvestidorProvider(loteId)),
              ),
              data: (lote) {
                if (lote == null) {
                  return _EstadoMensagem(
                    icon: Icons.location_off_outlined,
                    iconColor: inv.inkSecondary,
                    titulo: 'Lote não encontrado',
                    descricao:
                        'O lote solicitado não foi localizado ou não está disponível no momento.',
                    acaoLabel: 'Voltar ao painel',
                    onAcao: () => _voltar(themedContext),
                  );
                }

                return _LoteDetalheConteudo(lote: lote);
              },
            ),
          );
        },
      ),
    );
  }
}

class _LoteDetalheConteudo extends ConsumerWidget {
  final Lote lote;

  const _LoteDetalheConteudo({required this.lote});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scope = (construtoraId: lote.construtoraId, loteId: lote.id);
    final etapasAsync = ref.watch(etapasLoteInvestidorProvider(scope));
    final marcosAsync = ref.watch(marcosLoteInvestidorProvider(scope));

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isDesktop = constraints.maxWidth >= 900;
              final etapasCard = _EtapasObraSection(
                lote: lote,
                etapasAsync: etapasAsync,
                onRetry: () =>
                    ref.invalidate(etapasLoteInvestidorProvider(scope)),
              );
              final marcosCard = _TimelineMarcosSection(
                marcosAsync: marcosAsync,
                onRetry: () =>
                    ref.invalidate(marcosLoteInvestidorProvider(scope)),
              );

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _ResumoProgressoCard(lote: lote),
                  const SizedBox(height: 18),
                  if (isDesktop)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 7, child: etapasCard),
                        const SizedBox(width: 18),
                        Expanded(flex: 5, child: marcosCard),
                      ],
                    )
                  else ...[
                    etapasCard,
                    const SizedBox(height: 16),
                    marcosCard,
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ResumoProgressoCard extends StatelessWidget {
  final Lote lote;

  const _ResumoProgressoCard({required this.lote});

  String _formatarArea(double area) {
    if (area == area.roundToDouble()) {
      return '${area.toInt()} m²';
    }
    return '${area.toStringAsFixed(2).replaceAll('.', ',')} m²';
  }

  @override
  Widget build(BuildContext context) {
    final inv = context.investidorTheme;
    final textTheme = Theme.of(context).textTheme;
    final progresso = lote.progressoPercentual.clamp(0, 100);
    final logradouro = lote.logradouro?.trim();
    final hasLogradouro = logradouro != null && logradouro.isNotEmpty;
    final area = lote.areaTerrenoM2;
    final hasArea = area != null && area.isFinite && area > 0;
    final ringColor =
        progresso >= 100 ? inv.positiveInk : inv.accentPrimary;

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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lote.name.isNotEmpty ? lote.name : 'Lote ${lote.id}',
                        style: textTheme.titleLarge?.copyWith(
                          color: inv.heroInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (hasLogradouro) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 16,
                              color: inv.heroMuted,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                logradouro,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: inv.heroMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: ringColor.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: ringColor.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    '$progresso%',
                    style: textTheme.labelLarge?.copyWith(
                      color: inv.heroInk,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
            if (hasArea) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.16),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.square_foot_outlined,
                      size: 16,
                      color: inv.heroMuted,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Área do terreno: ${_formatarArea(area)}',
                        style: textTheme.bodyMedium?.copyWith(
                          color: inv.heroInk,
                          fontWeight: FontWeight.w500,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    'Progresso físico da obra',
                    style: textTheme.bodyMedium?.copyWith(
                      color: inv.heroMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    '${lote.etapasConcluidasCount} de ${lote.etapasTotalCount} etapas concluídas',
                    textAlign: TextAlign.end,
                    style: textTheme.bodyMedium?.copyWith(
                      color: inv.heroInk,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progresso / 100.0,
                minHeight: 10,
                backgroundColor: Colors.white.withValues(alpha: 0.16),
                valueColor: AlwaysStoppedAnimation<Color>(ringColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EtapasObraSection extends StatelessWidget {
  final Lote lote;
  final AsyncValue<List<Etapa>> etapasAsync;
  final VoidCallback onRetry;

  const _EtapasObraSection({
    required this.lote,
    required this.etapasAsync,
    required this.onRetry,
  });

  List<_EtapaExibicao> _buildFallbackEtapas() {
    final orderedTypes = List<EtapaTipo>.from(EtapaTipo.values)
      ..sort((a, b) => a.ordem.compareTo(b.ordem));
    return orderedTypes
        .map(
          (tipo) => _EtapaExibicao(
            ordem: tipo.ordem,
            nome: tipo.label,
            status: lote.statusEtapasMap[tipo.name] ?? EtapaStatus.pendente,
          ),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final inv = context.investidorTheme;
    final textTheme = Theme.of(context).textTheme;

    return _SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.checklist_rtl_outlined,
                size: 20,
                color: inv.accentPrimary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Etapas da Obra',
                  style: textTheme.titleMedium?.copyWith(color: inv.inkPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          etapasAsync.when(
            loading: () => Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: CircularProgressIndicator(color: inv.accentPrimary),
              ),
            ),
            error: (error, _) => _InlineErrorBanner(
              mensagem: 'Não foi possível carregar as etapas detalhadas.',
              onRetry: onRetry,
            ),
            data: (etapas) {
              final List<_EtapaExibicao> itens;
              if (etapas.isNotEmpty) {
                final ordenadas = List<Etapa>.from(etapas)
                  ..sort((a, b) => a.ordem.compareTo(b.ordem));
                itens = ordenadas
                    .map(
                      (e) => _EtapaExibicao(
                        ordem: e.ordem,
                        nome: e.nome,
                        status: e.status,
                      ),
                    )
                    .toList();
              } else {
                itens = _buildFallbackEtapas();
              }

              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: itens.length,
                separatorBuilder: (_, _) => Divider(
                  height: 16,
                  color: inv.borderHairline,
                ),
                itemBuilder: (context, index) {
                  return _EtapaRow(etapa: itens[index]);
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

class _EtapaExibicao {
  final int ordem;
  final String nome;
  final String status;

  const _EtapaExibicao({
    required this.ordem,
    required this.nome,
    required this.status,
  });
}

class _EtapaRow extends StatelessWidget {
  final _EtapaExibicao etapa;

  const _EtapaRow({required this.etapa});

  @override
  Widget build(BuildContext context) {
    final inv = context.investidorTheme;
    final textTheme = Theme.of(context).textTheme;

    final (label, bgColor, fgColor, badgeIcon) = switch (etapa.status) {
      EtapaStatus.concluida => (
        'Concluída',
        inv.positiveBg,
        inv.positiveInk,
        Icons.check_circle_outline,
      ),
      EtapaStatus.emAndamento => (
        'Em andamento',
        inv.infoBg,
        inv.infoInk,
        Icons.autorenew,
      ),
      _ => (
        'Pendente',
        inv.surfaceElevated,
        inv.inkSecondary,
        Icons.schedule,
      ),
    };

    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: etapa.status == EtapaStatus.concluida
                ? inv.positiveBg
                : inv.surfaceElevated,
            shape: BoxShape.circle,
            border: Border.all(
              color: etapa.status == EtapaStatus.concluida
                  ? inv.positiveInk
                  : inv.borderHairline,
            ),
          ),
          child: Text(
            '${etapa.ordem}',
            style: textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: etapa.status == EtapaStatus.concluida
                  ? inv.positiveInk
                  : inv.inkPrimary,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            etapa.nome,
            style: textTheme.bodyLarge?.copyWith(
              color: inv.inkPrimary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(999),
            border: etapa.status == EtapaStatus.pendente
                ? Border.all(color: inv.borderHairline)
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(badgeIcon, size: 14, color: fgColor),
              const SizedBox(width: 4),
              Text(
                label,
                style: textTheme.bodyMedium?.copyWith(
                  color: fgColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TimelineMarcosSection extends StatelessWidget {
  final AsyncValue<List<MarcoLoteInvestidor>> marcosAsync;
  final VoidCallback onRetry;

  const _TimelineMarcosSection({
    required this.marcosAsync,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final inv = context.investidorTheme;
    final textTheme = Theme.of(context).textTheme;

    return _SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.timeline, size: 20, color: inv.accentPrimary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Timeline de Marcos',
                  style: textTheme.titleMedium?.copyWith(color: inv.inkPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          marcosAsync.when(
            loading: () => Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: CircularProgressIndicator(color: inv.accentPrimary),
              ),
            ),
            error: (error, _) => _InlineErrorBanner(
              mensagem: 'Não foi possível carregar os marcos da obra.',
              onRetry: onRetry,
            ),
            data: (marcos) {
              final visiveis =
                  marcos.where((m) => m.visivelInvestidor).toList()
                    ..sort((a, b) => b.dataEvento.compareTo(a.dataEvento));

              if (visiveis.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Column(
                    children: [
                      Icon(
                        Icons.event_note_outlined,
                        size: 36,
                        color: inv.inkMuted,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Nenhum marco publicado para este lote até o momento.',
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium?.copyWith(
                          color: inv.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return Column(
                children: [
                  for (var i = 0; i < visiveis.length; i++)
                    _TimelineMarcoItem(
                      marco: visiveis[i],
                      isLast: i == visiveis.length - 1,
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TimelineMarcoItem extends StatelessWidget {
  final MarcoLoteInvestidor marco;
  final bool isLast;

  const _TimelineMarcoItem({
    required this.marco,
    required this.isLast,
  });

  String _formatarData(DateTime data) {
    final local = data.toLocal();
    final dia = local.day.toString().padLeft(2, '0');
    final mes = local.month.toString().padLeft(2, '0');
    final ano = local.year.toString().padLeft(4, '0');
    return '$dia/$mes/$ano';
  }

  @override
  Widget build(BuildContext context) {
    final inv = context.investidorTheme;
    final textTheme = Theme.of(context).textTheme;

    final (categoriaLabel, categoriaIcon, badgeBg, badgeFg) =
        switch (marco.categoria) {
      'burocratico' => (
        'Burocrático',
        Icons.description_outlined,
        inv.warningBg,
        inv.warningInk,
      ),
      'comercial' => (
        'Comercial',
        Icons.storefront_outlined,
        inv.positiveBg,
        inv.positiveInk,
      ),
      _ => (
        'Obra',
        Icons.construction_outlined,
        inv.infoBg,
        inv.infoInk,
      ),
    };

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 36,
            child: Column(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: badgeBg,
                    shape: BoxShape.circle,
                    border: Border.all(color: badgeFg.withValues(alpha: 0.4)),
                  ),
                  child: Icon(categoriaIcon, size: 16, color: badgeFg),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: inv.borderHairline,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: inv.isDark ? inv.surfaceElevated : inv.surfaceBase,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: inv.borderHairline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            categoriaLabel,
                            style: textTheme.bodyMedium?.copyWith(
                              color: badgeFg,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        Text(
                          _formatarData(marco.dataEvento),
                          style: textTheme.bodyMedium?.copyWith(
                            color: inv.inkMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      marco.titulo,
                      style: textTheme.bodyLarge?.copyWith(
                        color: inv.inkPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (marco.descricao.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        marco.descricao,
                        style: textTheme.bodyMedium?.copyWith(
                          color: inv.inkSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final Widget child;

  const _SectionCard({required this.child});

  @override
  Widget build(BuildContext context) {
    final inv = context.investidorTheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: inv.surfaceRaised,
        borderRadius: BorderRadius.circular(inv.cardRadius),
        border: Border.all(color: inv.borderHairline),
      ),
      child: child,
    );
  }
}

class _InlineErrorBanner extends StatelessWidget {
  final String mensagem;
  final VoidCallback onRetry;

  const _InlineErrorBanner({
    required this.mensagem,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final inv = context.investidorTheme;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: inv.dangerBg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: inv.dangerInk, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              mensagem,
              style: textTheme.bodyMedium?.copyWith(color: inv.dangerInk),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text('Tentar'),
          ),
        ],
      ),
    );
  }
}

class _EstadoMensagem extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String titulo;
  final String descricao;
  final String acaoLabel;
  final VoidCallback onAcao;

  const _EstadoMensagem({
    required this.icon,
    required this.iconColor,
    required this.titulo,
    required this.descricao,
    required this.acaoLabel,
    required this.onAcao,
  });

  @override
  Widget build(BuildContext context) {
    final inv = context.investidorTheme;
    final textTheme = Theme.of(context).textTheme;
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
                  titulo,
                  textAlign: TextAlign.center,
                  style: textTheme.titleMedium?.copyWith(
                    color: inv.inkPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  descricao,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: inv.inkSecondary,
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton(onPressed: onAcao, child: Text(acaoLabel)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
