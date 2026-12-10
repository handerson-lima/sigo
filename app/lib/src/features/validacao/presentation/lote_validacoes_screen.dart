import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../common_widgets/sigo_breadcrumbs.dart';
import '../../../common_widgets/sigo_layout.dart';
import '../../../core/contracts.dart';
import '../../../design_system/sigo_theme.dart';
import '../../authentication/data/user_repository.dart';
import '../../lotes/data/lote_repository.dart';
import '../../obras/presentation/current_permissions_provider.dart';
import '../../obras/routing/obra_routes.dart';
import '../data/validacao_repository.dart';
import '../domain/validacao_resumo.dart';
import '../domain/validacao_vistoria.dart';
import '../routing/validacao_routes.dart';

class LoteValidacoesScreen extends ConsumerWidget {
  final String construtoraId;
  final String obraId;
  final String loteId;
  final String? loteamentoId;
  final String? quadraId;

  const LoteValidacoesScreen({
    super.key,
    required this.construtoraId,
    required this.obraId,
    required this.loteId,
    this.loteamentoId,
    this.quadraId,
  });

  bool get _isHierarchical =>
      loteamentoId != null &&
      loteamentoId!.isNotEmpty &&
      quadraId != null &&
      quadraId!.isNotEmpty;

  String get _activeRoute => _isHierarchical
      ? ValidacaoPaths.loteNestedValidacoesFor(
          construtoraId,
          loteamentoId!,
          quadraId!,
          loteId,
        )
      : ValidacaoPaths.loteValidacoesFor(construtoraId, obraId, loteId);

  String get _novaValidacaoRoute => _isHierarchical
      ? ValidacaoPaths.loteNestedNovaValidacaoFor(
          construtoraId,
          loteamentoId!,
          quadraId!,
          loteId,
        )
      : ValidacaoPaths.novaValidacaoFor(construtoraId, obraId, loteId);

  String _editarValidacaoRoute(String validacaoId) => _isHierarchical
      ? ValidacaoPaths.loteNestedEditarValidacaoFor(
          construtoraId,
          loteamentoId!,
          quadraId!,
          loteId,
          validacaoId,
        )
      : ValidacaoPaths.editarValidacaoFor(
          construtoraId,
          obraId,
          loteId,
          validacaoId,
        );

  String _resolveBackRoute({required bool canLotes}) {
    if (_isHierarchical) {
      return canLotes
          ? '/construtoras/$construtoraId/loteamentos/$loteamentoId/quadras/$quadraId/lotes/$loteId/detalhes'
          : ValidacaoPaths.obraValidacoesFor(construtoraId, obraId);
    }
    return ObraPaths.dashboardFor(construtoraId, obraId);
  }

  Widget _buildStatusBadge(ValidacaoStatus status, SigoThemeExtension sigo) {
    Color bg;
    Color fg;
    IconData icon;

    switch (status) {
      case ValidacaoStatus.aprovado:
        bg = sigo.lotOnTimeBg;
        fg = sigo.lotOnTimeInk;
        icon = Icons.check_circle;
        break;
      case ValidacaoStatus.reprovado:
        bg = sigo.lotDelayedBg;
        fg = sigo.lotDelayedInk;
        icon = Icons.cancel;
        break;
      case ValidacaoStatus.reaberto:
        bg = sigo.lotPausedBg;
        fg = sigo.lotPausedInk;
        icon = Icons.refresh;
        break;
      case ValidacaoStatus.pendente:
        bg = sigo.infoBg;
        fg = sigo.infoInk;
        icon = Icons.pending;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: fg.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 4),
          Text(
            status.label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConsolidatedHeader(
    List<ValidacaoVistoria> vistorias,
    SigoThemeExtension sigo,
  ) {
    final resumo = calcularResumoQualidadeLote(vistorias);
    if (resumo.status == LoteQualidadeStatus.semVistorias) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: sigo.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: sigo.borderHairline),
        ),
        child: Row(
          children: [
            Icon(Icons.info_outline, color: sigo.inkSecondary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Este lote ainda não possui nenhuma vistoria de qualidade registrada.',
                style: TextStyle(color: sigo.inkPrimary),
              ),
            ),
          ],
        ),
      );
    }

    Color cardBg;
    Color borderCol;
    IconData statusIcon;
    Color iconCol;
    String title;
    String desc;

    switch (resumo.status) {
      case LoteQualidadeStatus.reprovado:
        cardBg = sigo.lotDelayedBg;
        borderCol = sigo.lotDelayedInk.withValues(alpha: 0.35);
        statusIcon = Icons.warning_amber_rounded;
        iconCol = sigo.lotDelayedInk;
        title = 'Atenção: Não-Conformidade Ativa no Lote';
        desc =
            'Existem vistorias reprovadas aguardando retrabalho e re-inspeção.';
        break;
      case LoteQualidadeStatus.reaberto:
        cardBg = sigo.lotPausedBg;
        borderCol = sigo.lotPausedInk.withValues(alpha: 0.35);
        statusIcon = Icons.sync_problem;
        iconCol = sigo.lotPausedInk;
        title = 'Re-inspeção em Andamento';
        desc = 'O lote passou por retrabalho e está em processo de reavaliação.';
        break;
      case LoteQualidadeStatus.aprovado:
        cardBg = sigo.lotOnTimeBg;
        borderCol = sigo.lotOnTimeInk.withValues(alpha: 0.35);
        statusIcon = Icons.verified;
        iconCol = sigo.lotOnTimeInk;
        title = 'Qualidade Conforme (100% Aprovado)';
        desc =
            'Todas as disciplinas avaliadas foram aprovadas sem pendências técnicas.';
        break;
      case LoteQualidadeStatus.pendente:
      case LoteQualidadeStatus.semVistorias:
        cardBg = sigo.infoBg;
        borderCol = sigo.infoInk.withValues(alpha: 0.35);
        statusIcon = Icons.assignment_turned_in;
        iconCol = sigo.infoInk;
        title = 'Vistorias em Preenchimento';
        desc = 'Existem checklists de qualidade pendentes de finalização.';
        break;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderCol),
      ),
      child: Row(
        children: [
          Icon(statusIcon, color: iconCol, size: 36),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: iconCol,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  desc,
                  style: TextStyle(fontSize: 13, color: sigo.inkPrimary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sigo = context.sigoTheme;
    final hasGoRouter = SigoBreadcrumbs.maybeStateOf(context) != null;
    final lote = ref.watch(watchLoteProvider(loteId)).value;
    final loteLabel = (lote != null && lote.name.trim().isNotEmpty)
        ? lote.name.trim()
        : 'Lote: $loteId';
    final isDev = ref.watch(trustedDevProvider).value == true;
    final cm = ref.watch(construtoraPermissionProvider(construtoraId)).value;
    final centralModules = normalizeRawModules(
      cm?['modules'],
      cm?['allowedModules'],
    );
    final obraMember = ref
        .watch(
          currentPermissionsProvider((
            construtoraId: construtoraId,
            obraId: obraId,
          )),
        )
        .value;
    final canLotes =
        isDev ||
        isConstrutoraAdminMember(cm) ||
        (cm?['isActive'] == true && centralModules.contains('lotes')) ||
        (obraMember != null &&
            obraMember.isActive &&
            (obraMember.isAdmin ||
                obraMember.modules.map(normalizeModule).contains('lotes')));
    final backRoute = _resolveBackRoute(canLotes: canLotes);
    final vistoriasAsync = ref.watch(
      loteVistoriasStreamProvider((
        construtoraId: construtoraId,
        obraId: obraId,
        loteId: loteId,
      )),
    );

    final df = DateFormat('dd/MM/yyyy HH:mm');

    return SigoLayout(
      title: 'Validação & Qualidade do Lote',
      activeRoute: _activeRoute,
      actions: [
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: sigo.actionBlue,
            foregroundColor: sigo.onAccent,
          ),
          onPressed: () {
            context.go(_novaValidacaoRoute);
          },
          icon: const Icon(Icons.playlist_add),
          label: const Text('Nova Vistoria'),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasGoRouter) const SigoBreadcrumbs(),
          Row(
            children: [
              IconButton(
                key: const Key('lote_validacoes_voltar_btn'),
                icon: const Icon(Icons.arrow_back),
                onPressed: () {
                  context.go(backRoute);
                },
                tooltip: _isHierarchical
                    ? (canLotes
                          ? 'Voltar aos Detalhes do Lote'
                          : 'Voltar às Validações da Obra')
                    : 'Voltar ao Painel',
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  loteLabel,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: sigo.inkPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          vistoriasAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) =>
                Center(child: Text('Erro ao carregar vistorias: $err')),
            data: (vistorias) {
              return Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildConsolidatedHeader(vistorias, sigo),
                    const SizedBox(height: 24),
                    Text(
                      'Histórico de Inspeções (${vistorias.length})',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: sigo.inkPrimary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (vistorias.isEmpty)
                      Expanded(
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.checklist,
                                size: 64,
                                color: sigo.inkDisabled,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Nenhuma vistoria realizada para este lote.',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: sigo.inkSecondary,
                                ),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: sigo.actionBlue,
                                  foregroundColor: sigo.onAccent,
                                ),
                                onPressed: () {
                                  context.go(_novaValidacaoRoute);
                                },
                                icon: const Icon(Icons.add_task),
                                label: const Text('Iniciar Vistoria'),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      Expanded(
                        child: ListView.separated(
                          itemCount: vistorias.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final vistoria = vistorias[index];
                            final Color avatarBg = vistoria.isAprovado
                                ? sigo.lotOnTimeBg
                                : (vistoria.isReprovado
                                      ? sigo.lotDelayedBg
                                      : (vistoria.isReaberto
                                            ? sigo.lotPausedBg
                                            : sigo.infoBg));
                            final Color avatarFg = vistoria.isAprovado
                                ? sigo.lotOnTimeInk
                                : (vistoria.isReprovado
                                      ? sigo.lotDelayedInk
                                      : (vistoria.isReaberto
                                            ? sigo.lotPausedInk
                                            : sigo.infoInk));
                            return Card(
                              elevation: sigo.isDark ? 0 : 1,
                              color: sigo.surfaceRaised,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                                side: BorderSide(color: sigo.borderHairline),
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () {
                                  context.go(
                                    _editarValidacaoRoute(vistoria.id),
                                  );
                                },
                                child: Padding(
                                  padding: const EdgeInsets.all(16.0),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        backgroundColor: avatarBg,
                                        child: Icon(
                                          vistoria.isAprovado
                                              ? Icons.check
                                              : (vistoria.isReprovado
                                                    ? Icons.priority_high
                                                    : Icons.edit_document),
                                          color: avatarFg,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    vistoria.templateTitulo,
                                                    style: TextStyle(
                                                      fontSize: 16,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: sigo.inkPrimary,
                                                    ),
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 6,
                                                        vertical: 2,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: sigo.lotCompleteBg,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          6,
                                                        ),
                                                    border: Border.all(
                                                      color: sigo.lotCompleteInk
                                                          .withValues(
                                                            alpha: 0.35,
                                                          ),
                                                    ),
                                                  ),
                                                  child: Text(
                                                    'v${vistoria.templateVersion}',
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color:
                                                          sigo.lotCompleteInk,
                                                      fontFeatures: const [
                                                        FontFeature.tabularFigures(),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              'Inspetor: ${vistoria.inspetorNome} • Data: ${df.format(vistoria.dataVistoria)}',
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: sigo.inkSecondary,
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'Itens: ${vistoria.totalConformes} conformes / ${vistoria.totalNaoConformes} reprovados / ${vistoria.totalNaoSeAplica} N/A',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: vistoria.hasNaoConforme
                                                    ? sigo.lotDelayedInk
                                                    : sigo.inkSecondary,
                                                fontWeight:
                                                    vistoria.hasNaoConforme
                                                    ? FontWeight.bold
                                                    : FontWeight.normal,
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          _buildStatusBadge(
                                            vistoria.status,
                                            sigo,
                                          ),
                                          const SizedBox(height: 8),
                                          Icon(
                                            Icons.chevron_right,
                                            color: sigo.inkDisabled,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
