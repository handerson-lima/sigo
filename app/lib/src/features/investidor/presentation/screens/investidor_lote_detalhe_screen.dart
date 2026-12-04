import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../design_system/sigo_theme.dart';
import '../../../etapas/domain/etapa.dart';
import '../../../lotes/domain/lote.dart';
import '../../application/investidor_providers.dart';
import '../../domain/investidor_models.dart';

/// Tela mobile-first de acompanhamento físico e timeline de marcos de um lote
/// para o Portal do Investidor.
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
    final sigo =
        Theme.of(context).extension<SigoThemeExtension>() ?? SigoTheme.extension;
    final loteAsync = ref.watch(loteInvestidorProvider(loteId));

    return Scaffold(
      backgroundColor: sigo.surfaceBase,
      appBar: AppBar(
        title: const Text('Acompanhamento da Obra'),
        backgroundColor: sigo.surfaceRaised,
        foregroundColor: sigo.inkPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Voltar',
          onPressed: () => _voltar(context),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: sigo.borderHairline),
        ),
      ),
      body: loteAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(),
        ),
        error: (error, _) => _EstadoMensagem(
          icon: Icons.error_outline,
          iconColor: sigo.danger,
          titulo: 'Não foi possível carregar o lote',
          descricao: 'Ocorreu um erro ao buscar os dados da obra. Tente novamente.',
          acaoLabel: 'Tentar novamente',
          onAcao: () => ref.invalidate(loteInvestidorProvider(loteId)),
        ),
        data: (lote) {
          if (lote == null) {
            return _EstadoMensagem(
              icon: Icons.location_off_outlined,
              iconColor: sigo.inkSecondary,
              titulo: 'Lote não encontrado',
              descricao:
                  'O lote solicitado não foi localizado ou não está disponível no momento.',
              acaoLabel: 'Voltar ao painel',
              onAcao: () => _voltar(context),
            );
          }

          return _LoteDetalheConteudo(lote: lote);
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
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ResumoProgressoCard(lote: lote),
              const SizedBox(height: 16),
              _EtapasObraSection(
                lote: lote,
                etapasAsync: etapasAsync,
                onRetry: () => ref.invalidate(etapasLoteInvestidorProvider(scope)),
              ),
              const SizedBox(height: 16),
              _TimelineMarcosSection(
                marcosAsync: marcosAsync,
                onRetry: () => ref.invalidate(marcosLoteInvestidorProvider(scope)),
              ),
              const SizedBox(height: 24),
            ],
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
    final sigo =
        Theme.of(context).extension<SigoThemeExtension>() ?? SigoTheme.extension;
    final textTheme = Theme.of(context).textTheme;
    final progresso = lote.progressoPercentual.clamp(0, 100);
    final logradouro = lote.logradouro?.trim();
    final hasLogradouro = logradouro != null && logradouro.isNotEmpty;
    final area = lote.areaTerrenoM2;
    final hasArea = area != null && area.isFinite && area > 0;

    return _SectionCard(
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
                        color: sigo.inkPrimary,
                      ),
                    ),
                    if (hasLogradouro) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 16,
                            color: sigo.inkSecondary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              logradouro,
                              style: textTheme.bodyMedium?.copyWith(
                                color: sigo.inkSecondary,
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
                  color: sigo.lotCompleteBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$progresso%',
                  style: textTheme.labelLarge?.copyWith(
                    color: sigo.lotCompleteInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (hasArea) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: sigo.surfaceBase,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: sigo.borderHairline),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.square_foot_outlined,
                    size: 16,
                    color: sigo.inkSecondary,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Área do terreno: ${_formatarArea(area)}',
                      style: textTheme.bodyMedium?.copyWith(
                        color: sigo.inkPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  'Progresso físico da obra',
                  style: textTheme.bodyMedium?.copyWith(
                    color: sigo.inkSecondary,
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
                    color: sigo.inkPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progresso / 100.0,
              minHeight: 10,
              backgroundColor: sigo.borderHairline,
              valueColor: AlwaysStoppedAnimation<Color>(
                progresso >= 100 ? sigo.lotOnTimeInk : sigo.actionBlue,
              ),
            ),
          ),
        ],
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
    final sigo =
        Theme.of(context).extension<SigoThemeExtension>() ?? SigoTheme.extension;
    final textTheme = Theme.of(context).textTheme;

    return _SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.checklist_rtl_outlined, size: 20, color: sigo.actionBlue),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Etapas da Obra',
                  style: textTheme.titleMedium?.copyWith(color: sigo.inkPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          etapasAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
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
                  color: sigo.borderHairline,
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
    final sigo =
        Theme.of(context).extension<SigoThemeExtension>() ?? SigoTheme.extension;
    final textTheme = Theme.of(context).textTheme;

    final (label, bgColor, fgColor, badgeIcon) = switch (etapa.status) {
      EtapaStatus.concluida => (
        'Concluída',
        sigo.lotOnTimeBg,
        sigo.lotOnTimeInk,
        Icons.check_circle_outline,
      ),
      EtapaStatus.emAndamento => (
        'Em andamento',
        sigo.lotCompleteBg,
        sigo.lotCompleteInk,
        Icons.autorenew,
      ),
      _ => (
        'Pendente',
        sigo.surfaceBase,
        sigo.inkSecondary,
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
                ? sigo.lotOnTimeBg
                : sigo.surfaceBase,
            shape: BoxShape.circle,
            border: Border.all(
              color: etapa.status == EtapaStatus.concluida
                  ? sigo.lotOnTimeInk
                  : sigo.borderHairline,
            ),
          ),
          child: Text(
            '${etapa.ordem}',
            style: textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: etapa.status == EtapaStatus.concluida
                  ? sigo.lotOnTimeInk
                  : sigo.inkPrimary,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            etapa.nome,
            style: textTheme.bodyLarge?.copyWith(
              color: sigo.inkPrimary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(16),
            border: etapa.status == EtapaStatus.pendente
                ? Border.all(color: sigo.borderHairline)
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
    final sigo =
        Theme.of(context).extension<SigoThemeExtension>() ?? SigoTheme.extension;
    final textTheme = Theme.of(context).textTheme;

    return _SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.timeline, size: 20, color: sigo.actionBlue),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Timeline de Marcos',
                  style: textTheme.titleMedium?.copyWith(color: sigo.inkPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          marcosAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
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
                        color: sigo.inkDisabled,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Nenhum marco publicado para este lote até o momento.',
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium?.copyWith(
                          color: sigo.inkSecondary,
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
    final sigo =
        Theme.of(context).extension<SigoThemeExtension>() ?? SigoTheme.extension;
    final textTheme = Theme.of(context).textTheme;

    final (categoriaLabel, categoriaIcon, badgeBg, badgeFg) =
        switch (marco.categoria) {
      'burocratico' => (
        'Burocrático',
        Icons.description_outlined,
        sigo.lotPausedBg,
        sigo.lotPausedInk,
      ),
      'comercial' => (
        'Comercial',
        Icons.storefront_outlined,
        sigo.lotOnTimeBg,
        sigo.lotOnTimeInk,
      ),
      _ => (
        'Obra',
        Icons.construction_outlined,
        sigo.lotCompleteBg,
        sigo.lotCompleteInk,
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
                      color: sigo.borderHairline,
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
                  color: sigo.surfaceBase,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: sigo.borderHairline),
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
                            borderRadius: BorderRadius.circular(12),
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
                            color: sigo.inkSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      marco.titulo,
                      style: textTheme.bodyLarge?.copyWith(
                        color: sigo.inkPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (marco.descricao.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        marco.descricao,
                        style: textTheme.bodyMedium?.copyWith(
                          color: sigo.inkSecondary,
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
    final sigo =
        Theme.of(context).extension<SigoThemeExtension>() ?? SigoTheme.extension;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: sigo.surfaceRaised,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: sigo.borderHairline),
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
    final sigo =
        Theme.of(context).extension<SigoThemeExtension>() ?? SigoTheme.extension;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: sigo.lotDelayedBg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: sigo.lotDelayedInk, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              mensagem,
              style: textTheme.bodyMedium?.copyWith(color: sigo.lotDelayedInk),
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
    final sigo =
        Theme.of(context).extension<SigoThemeExtension>() ?? SigoTheme.extension;
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 48, color: iconColor),
              const SizedBox(height: 12),
              Text(
                titulo,
                textAlign: TextAlign.center,
                style: textTheme.titleMedium?.copyWith(color: sigo.inkPrimary),
              ),
              const SizedBox(height: 8),
              Text(
                descricao,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(color: sigo.inkSecondary),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: onAcao,
                child: Text(acaoLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
