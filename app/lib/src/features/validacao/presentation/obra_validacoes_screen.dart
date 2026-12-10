import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../common_widgets/sigo_breadcrumbs.dart';
import '../../../common_widgets/sigo_empty_state.dart';
import '../../../common_widgets/sigo_error_state.dart';
import '../../../common_widgets/sigo_layout.dart';
import '../../../core/contracts.dart';
import '../../../design_system/sigo_theme.dart';
import '../../authentication/data/user_repository.dart';
import '../../loteamentos/data/loteamento_repository.dart';
import '../../loteamentos/domain/loteamento.dart';
import '../../lotes/data/lote_repository.dart';
import '../../lotes/domain/lote.dart';
import '../../obras/presentation/current_permissions_provider.dart';
import '../data/validacao_repository.dart';
import '../domain/validacao_resumo.dart';
import '../domain/validacao_template.dart';
import '../domain/validacao_vistoria.dart';
import '../routing/validacao_routes.dart';

class ObraValidacoesScreen extends ConsumerStatefulWidget {
  final String construtoraId;
  final String obraId;

  const ObraValidacoesScreen({
    super.key,
    required this.construtoraId,
    required this.obraId,
  });

  @override
  ConsumerState<ObraValidacoesScreen> createState() =>
      _ObraValidacoesScreenState();
}

class _ObraValidacoesScreenState extends ConsumerState<ObraValidacoesScreen> {
  final TextEditingController _buscaController = TextEditingController();
  LoteQualidadeStatus? _statusFiltro;
  String _disciplinaFiltro = 'todas';
  String _termoBusca = '';

  @override
  void dispose() {
    _buscaController.dispose();
    super.dispose();
  }

  static const _disciplinasBase = <String>[
    'alvenaria',
    'estrutura',
    'fundacao',
    'eletrica',
    'hidraulica',
    'pintura',
    'acabamento',
    'cobertura',
  ];

  @override
  Widget build(BuildContext context) {
    final sigo = context.sigoTheme;
    final hasGoRouter = SigoBreadcrumbs.maybeStateOf(context) != null;

    final vistoriasAsync = ref.watch(
      obraVistoriasStreamProvider((
        construtoraId: widget.construtoraId,
        obraId: widget.obraId,
      )),
    );
    final loteamentosAsync = ref.watch(
      watchLoteamentosProvider((construtoraId: widget.construtoraId)),
    );

    final LoteamentosLotesParams? lotesParams;
    if (loteamentosAsync.hasValue) {
      final matchedLoteamentoIds = (loteamentosAsync.value ?? const <Loteamento>[])
          .where(
            (l) => l.effectiveObraId == widget.obraId || l.id == widget.obraId,
          )
          .map((l) => l.id)
          .toList();
      final targetLoteamentoIds = matchedLoteamentoIds.isNotEmpty
          ? matchedLoteamentoIds
          : <String>[widget.obraId];
      lotesParams = LoteamentosLotesParams(
        construtoraId: widget.construtoraId,
        loteamentoIds: targetLoteamentoIds,
      );
    } else {
      lotesParams = null;
    }

    final lotesAsync = lotesParams != null
        ? ref.watch(watchLotesPorLoteamentosProvider(lotesParams))
        : null;

    final isDev = ref.watch(trustedDevProvider).value == true;
    final cm = ref
        .watch(construtoraPermissionProvider(widget.construtoraId))
        .value;
    final canTemplates =
        isDev ||
        isConstrutoraAdminMember(cm) ||
        (cm?['isActive'] == true &&
            normalizeRawModules(
              cm?['modules'],
              cm?['allowedModules'],
            ).contains('validacao'));

    final activeRoute = ValidacaoPaths.obraValidacoesFor(
      widget.construtoraId,
      widget.obraId,
    );

    return SigoLayout(
      title: 'Validação & Qualidade',
      activeRoute: activeRoute,
      actions: [
        if (canTemplates)
          OutlinedButton.icon(
            key: const Key('obra_validacoes_templates_btn'),
            style: OutlinedButton.styleFrom(
              foregroundColor: sigo.focusHeader,
              side: BorderSide(color: sigo.focusHeader.withValues(alpha: 0.45)),
            ),
            onPressed: () {
              context.go(ValidacaoPaths.templatesFor(widget.construtoraId));
            },
            icon: const Icon(Icons.rule, size: 18),
            label: const Text('Templates'),
          ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasGoRouter) const SigoBreadcrumbs(),
          Expanded(
            child: _buildBody(
              context,
              sigo,
              vistoriasAsync,
              loteamentosAsync,
              lotesParams,
              lotesAsync,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    SigoThemeExtension sigo,
    AsyncValue<List<ValidacaoVistoria>> vistoriasAsync,
    AsyncValue<List<Loteamento>> loteamentosAsync,
    LoteamentosLotesParams? lotesParams,
    AsyncValue<List<Lote>>? lotesAsync,
  ) {
    if ((vistoriasAsync.isLoading && !vistoriasAsync.hasValue) ||
        (loteamentosAsync.isLoading && !loteamentosAsync.hasValue) ||
        (lotesAsync != null && lotesAsync.isLoading && !lotesAsync.hasValue)) {
      return const Center(child: CircularProgressIndicator());
    }
    if (vistoriasAsync.hasError && !vistoriasAsync.hasValue) {
      return SigoErrorState(
        message: 'Não foi possível carregar as vistorias da obra.',
        cause: vistoriasAsync.error,
        onRetry: () => ref.invalidate(
          obraVistoriasStreamProvider((
            construtoraId: widget.construtoraId,
            obraId: widget.obraId,
          )),
        ),
      );
    }
    if (loteamentosAsync.hasError && !loteamentosAsync.hasValue) {
      return SigoErrorState(
        message: 'Não foi possível carregar os loteamentos da obra.',
        cause: loteamentosAsync.error,
        onRetry: () => ref.invalidate(
          watchLoteamentosProvider((construtoraId: widget.construtoraId)),
        ),
      );
    }
    if (lotesAsync != null && lotesAsync.hasError && !lotesAsync.hasValue) {
      return SigoErrorState(
        message: 'Não foi possível carregar os lotes da obra.',
        cause: lotesAsync.error,
        onRetry: () {
          if (lotesParams != null) {
            ref.invalidate(watchLotesPorLoteamentosProvider(lotesParams));
          }
        },
      );
    }

    final todasVistorias = vistoriasAsync.value ?? const <ValidacaoVistoria>[];
    final todosLotes = lotesAsync?.asData?.value ?? const <Lote>[];
    final lotesById = <String, Lote>{for (final l in todosLotes) l.id: l};

    final disciplinasDisponiveis = <String>{
      ..._disciplinasBase,
      for (final v in todasVistorias)
        if (v.disciplina.trim().isNotEmpty) v.disciplina.trim().toLowerCase(),
    }.toList()
      ..sort();

    final vistoriasPorDisciplina = _disciplinaFiltro == 'todas'
        ? todasVistorias
        : todasVistorias
              .where(
                (v) =>
                    v.disciplina.trim().toLowerCase() ==
                    _disciplinaFiltro.toLowerCase(),
              )
              .toList();

    final resumosPorLote = agruparResumoQualidadePorLote(vistoriasPorDisciplina);
    final vistoriasPorLote = <String, List<ValidacaoVistoria>>{};
    for (final v in vistoriasPorDisciplina) {
      final key = v.loteId.trim();
      if (key.isEmpty) continue;
      (vistoriasPorLote[key] ??= <ValidacaoVistoria>[]).add(v);
    }

    final loteIds = <String>{
      if (_disciplinaFiltro == 'todas') ...lotesById.keys,
      ...resumosPorLote.keys,
    };

    final entries = loteIds.map((loteId) {
      final lote = lotesById[loteId];
      final resumo = resumosPorLote[loteId] ?? LoteQualidadeResumo.vazio;
      final nome = (lote != null && lote.name.trim().isNotEmpty)
          ? lote.name.trim()
          : 'Lote: $loteId';
      final vistorias = vistoriasPorLote[loteId] ?? const <ValidacaoVistoria>[];
      return _LoteQualidadeEntry(
        loteId: loteId,
        lote: lote,
        displayName: nome,
        resumo: resumo,
        vistorias: vistorias,
      );
    }).toList();

    // Ordenação determinística por criticidade.
    entries.sort((a, b) {
      final ordemCmp = a.resumo.status.criticidadeOrdem.compareTo(
        b.resumo.status.criticidadeOrdem,
      );
      if (ordemCmp != 0) return ordemCmp;
      final ncCmp = b.resumo.naoConformidadesAtivasCount.compareTo(
        a.resumo.naoConformidadesAtivasCount,
      );
      if (ncCmp != 0) return ncCmp;
      return a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase());
    });

    final countByStatus = <LoteQualidadeStatus, int>{
      for (final st in LoteQualidadeStatus.values) st: 0,
    };
    for (final entry in entries) {
      countByStatus[entry.resumo.status] =
          (countByStatus[entry.resumo.status] ?? 0) + 1;
    }

    final busca = _termoBusca.trim().toLowerCase();
    final filtrados = entries.where((entry) {
      if (_statusFiltro != null && entry.resumo.status != _statusFiltro) {
        return false;
      }
      if (busca.isNotEmpty) {
        final matchNome = entry.displayName.toLowerCase().contains(busca);
        final matchLogradouro =
            entry.lote?.logradouro?.toLowerCase().contains(busca) ?? false;
        final matchVistoria = entry.vistorias.any(
          (v) =>
              v.templateTitulo.toLowerCase().contains(busca) ||
              v.disciplina.toLowerCase().contains(busca) ||
              v.inspetorNome.toLowerCase().contains(busca),
        );
        if (!matchNome && !matchLogradouro && !matchVistoria) {
          return false;
        }
      }
      return true;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildKpiBar(sigo, entries.length, countByStatus),
        const SizedBox(height: 16),
        _buildFilterBar(sigo, disciplinasDisponiveis),
        const SizedBox(height: 16),
        Expanded(
          child: filtrados.isEmpty
              ? SigoEmptyState(
                  message: entries.isEmpty
                      ? 'Nenhum lote ou vistoria encontrada para esta obra.'
                      : 'Nenhum lote corresponde aos filtros aplicados.',
                  icon: Icons.rule_folder_outlined,
                  action: entries.isNotEmpty
                      ? OutlinedButton.icon(
                          onPressed: () {
                            _buscaController.clear();
                            setState(() {
                              _statusFiltro = null;
                              _disciplinaFiltro = 'todas';
                              _termoBusca = '';
                            });
                          },
                          icon: const Icon(Icons.filter_alt_off),
                          label: const Text('Limpar filtros'),
                        )
                      : null,
                )
              : ListView.separated(
                  itemCount: filtrados.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    return _buildLoteCard(context, sigo, filtrados[index]);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildKpiBar(
    SigoThemeExtension sigo,
    int totalLotes,
    Map<LoteQualidadeStatus, int> counts,
  ) {
    final kpis = <({
      Key key,
      String label,
      int count,
      LoteQualidadeStatus? status,
      Color bg,
      Color fg,
      IconData icon,
    })>[
      (
        key: const Key('kpi_qualidade_todos'),
        label: 'Todos',
        count: totalLotes,
        status: null,
        bg: sigo.surfaceElevated,
        fg: sigo.inkPrimary,
        icon: Icons.grid_view_rounded,
      ),
      (
        key: const Key('kpi_qualidade_reprovado'),
        label: 'Reprovados',
        count: counts[LoteQualidadeStatus.reprovado] ?? 0,
        status: LoteQualidadeStatus.reprovado,
        bg: sigo.lotDelayedBg,
        fg: sigo.lotDelayedInk,
        icon: Icons.warning_amber_rounded,
      ),
      (
        key: const Key('kpi_qualidade_reaberto'),
        label: 'Re-inspeção',
        count: counts[LoteQualidadeStatus.reaberto] ?? 0,
        status: LoteQualidadeStatus.reaberto,
        bg: sigo.lotPausedBg,
        fg: sigo.lotPausedInk,
        icon: Icons.refresh,
      ),
      (
        key: const Key('kpi_qualidade_pendente'),
        label: 'Pendentes',
        count: counts[LoteQualidadeStatus.pendente] ?? 0,
        status: LoteQualidadeStatus.pendente,
        bg: sigo.infoBg,
        fg: sigo.infoInk,
        icon: Icons.pending_actions,
      ),
      (
        key: const Key('kpi_qualidade_aprovado'),
        label: 'Aprovados',
        count: counts[LoteQualidadeStatus.aprovado] ?? 0,
        status: LoteQualidadeStatus.aprovado,
        bg: sigo.lotOnTimeBg,
        fg: sigo.lotOnTimeInk,
        icon: Icons.verified_outlined,
      ),
      (
        key: const Key('kpi_qualidade_semVistorias'),
        label: 'Sem Vistoria',
        count: counts[LoteQualidadeStatus.semVistorias] ?? 0,
        status: LoteQualidadeStatus.semVistorias,
        bg: sigo.surfaceBase,
        fg: sigo.inkSecondary,
        icon: Icons.assignment_late_outlined,
      ),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: kpis.map((kpi) {
          final isSelected = _statusFiltro == kpi.status;
          return Padding(
            padding: const EdgeInsets.only(right: 10),
            child: InkWell(
              key: kpi.key,
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                setState(() {
                  if (kpi.status == null) {
                    _statusFiltro = null;
                  } else if (_statusFiltro == kpi.status) {
                    _statusFiltro = null;
                  } else {
                    _statusFiltro = kpi.status;
                  }
                });
              },
              child: Container(
                constraints: const BoxConstraints(minWidth: 124),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? kpi.bg : sigo.surfaceRaised,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? kpi.fg : sigo.borderHairline,
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(kpi.icon, size: 16, color: kpi.fg),
                        const SizedBox(width: 6),
                        Text(
                          '${kpi.count}',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: kpi.fg,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      kpi.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isSelected ? kpi.fg : sigo.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildFilterBar(
    SigoThemeExtension sigo,
    List<String> disciplinasDisponiveis,
  ) {
    final effectiveDisciplina =
        _disciplinaFiltro == 'todas' ||
            disciplinasDisponiveis.contains(_disciplinaFiltro)
        ? _disciplinaFiltro
        : 'todas';

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 680;
        final searchField = TextField(
          key: const Key('obra_validacoes_busca_field'),
          controller: _buscaController,
          decoration: const InputDecoration(
            hintText: 'Buscar por lote, logradouro, template ou inspetor...',
            prefixIcon: Icon(Icons.search),
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
          onChanged: (val) => setState(() => _termoBusca = val),
        );

        final dropdown = KeyedSubtree(
          key: const Key('obra_validacoes_disciplina_filter'),
          child: DropdownButtonFormField<String>(
            key: ValueKey(effectiveDisciplina),
            isExpanded: true,
            initialValue: effectiveDisciplina,
            decoration: const InputDecoration(
              labelText: 'Disciplina',
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
            items: [
              const DropdownMenuItem(
                value: 'todas',
                child: Text('Todas as Disciplinas'),
              ),
              ...disciplinasDisponiveis.map(
                (d) => DropdownMenuItem(
                  value: d,
                  child: Text(
                    ValidacaoTemplate.formatarDisciplina(d),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
            onChanged: (val) {
              if (val != null) {
                setState(() => _disciplinaFiltro = val);
              }
            },
          ),
        );

        if (isCompact) {
          return Column(
            children: [
              searchField,
              const SizedBox(height: 12),
              dropdown,
            ],
          );
        }

        return Row(
          children: [
            Expanded(flex: 2, child: searchField),
            const SizedBox(width: 12),
            Expanded(flex: 1, child: dropdown),
          ],
        );
      },
    );
  }

  Widget _buildLoteCard(
    BuildContext context,
    SigoThemeExtension sigo,
    _LoteQualidadeEntry entry,
  ) {
    final resumo = entry.resumo;
    final (Color bg, Color fg, IconData icon) = switch (resumo.status) {
      LoteQualidadeStatus.reprovado => (
        sigo.lotDelayedBg,
        sigo.lotDelayedInk,
        Icons.warning_amber_rounded,
      ),
      LoteQualidadeStatus.reaberto => (
        sigo.lotPausedBg,
        sigo.lotPausedInk,
        Icons.refresh,
      ),
      LoteQualidadeStatus.pendente => (
        sigo.infoBg,
        sigo.infoInk,
        Icons.pending,
      ),
      LoteQualidadeStatus.aprovado => (
        sigo.lotOnTimeBg,
        sigo.lotOnTimeInk,
        Icons.check_circle,
      ),
      LoteQualidadeStatus.semVistorias => (
        sigo.surfaceBase,
        sigo.inkSecondary,
        Icons.assignment_outlined,
      ),
    };

    final lote = entry.lote;
    final verVistoriasRoute = lote != null
        ? ValidacaoPaths.loteNestedValidacoesFor(
            widget.construtoraId,
            lote.loteamentoId,
            lote.quadraId,
            lote.id,
          )
        : ValidacaoPaths.loteValidacoesFor(
            widget.construtoraId,
            widget.obraId,
            entry.loteId,
          );
    final novaVistoriaRoute = lote != null
        ? ValidacaoPaths.loteNestedNovaValidacaoFor(
            widget.construtoraId,
            lote.loteamentoId,
            lote.quadraId,
            lote.id,
          )
        : ValidacaoPaths.novaValidacaoFor(
            widget.construtoraId,
            widget.obraId,
            entry.loteId,
          );

    final df = DateFormat('dd/MM/yyyy HH:mm');
    final ultima = resumo.ultimaVistoria;

    return Card(
      key: Key('obra_validacoes_lote_${entry.loteId}'),
      elevation: sigo.isDark ? 0 : 1,
      color: sigo.surfaceRaised,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: resumo.temAlerta
              ? fg.withValues(alpha: 0.45)
              : sigo.borderHairline,
          width: resumo.temAlerta ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => context.go(verVistoriasRoute),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    backgroundColor: bg,
                    foregroundColor: fg,
                    child: Icon(icon, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.displayName,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: sigo.inkPrimary,
                          ),
                        ),
                        if (lote?.logradouro != null &&
                            lote!.logradouro!.trim().isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            lote.logradouro!.trim(),
                            style: TextStyle(
                              fontSize: 13,
                              color: sigo.inkSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: fg.withValues(alpha: 0.35)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon, size: 14, color: fg),
                        const SizedBox(width: 4),
                        Text(
                          resumo.status == LoteQualidadeStatus.reprovado
                              ? 'Reprovado (${resumo.naoConformidadesAtivasCount})'
                              : resumo.status.label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: fg,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (resumo.totalVistorias == 0)
                Text(
                  'Nenhuma vistoria registrada para este lote.',
                  style: TextStyle(fontSize: 13, color: sigo.inkSecondary),
                )
              else ...[
                Text(
                  '${resumo.totalVistorias} vistoria(s) • '
                  '${resumo.aprovadasCount} aprovada(s) • '
                  '${resumo.reprovadasCount} reprovada(s) • '
                  '${resumo.reabertasCount} reaberta(s)',
                  style: TextStyle(
                    fontSize: 13,
                    color: sigo.inkPrimary,
                    fontWeight: FontWeight.w500,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (ultima != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Última: ${ultima.templateTitulo} (${ValidacaoTemplate.formatarDisciplina(ultima.disciplina)}) • ${df.format(ultima.dataVistoria)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: sigo.inkSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => context.go(verVistoriasRoute),
                    icon: const Icon(Icons.list_alt_outlined, size: 16),
                    label: const Text('Ver Vistorias'),
                  ),
                  FilledButton.icon(
                    onPressed: () => context.go(novaVistoriaRoute),
                    icon: const Icon(Icons.add_task_outlined, size: 16),
                    label: const Text('Nova Vistoria'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoteQualidadeEntry {
  final String loteId;
  final Lote? lote;
  final String displayName;
  final LoteQualidadeResumo resumo;
  final List<ValidacaoVistoria> vistorias;

  const _LoteQualidadeEntry({
    required this.loteId,
    required this.lote,
    required this.displayName,
    required this.resumo,
    required this.vistorias,
  });
}
