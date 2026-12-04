import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../common_widgets/sigo_layout.dart';
import '../../../design_system/sigo_theme.dart';
import '../data/chamada_repository.dart';
import '../domain/chamada_diaria.dart';
import 'widgets/chamada_audit_timeline_dialog.dart';

class ChamadasListScreen extends ConsumerStatefulWidget {
  final String construtoraId;
  final String obraId;

  const ChamadasListScreen({
    super.key,
    required this.construtoraId,
    required this.obraId,
  });

  @override
  ConsumerState<ChamadasListScreen> createState() => _ChamadasListScreenState();
}

class _ChamadasListScreenState extends ConsumerState<ChamadasListScreen> {
  String _statusFilter = 'todas'; // 'todas' | 'confirmada' | 'retificada'

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final chamadasAsync = ref.watch(
      chamadasStreamProvider((
        construtoraId: widget.construtoraId,
        obraId: widget.obraId,
      )),
    );

    return SigoLayout(
      title: 'Chamada Diária (RH)',
      activeRoute:
          '/construtoras/${widget.construtoraId}/obra/${widget.obraId}/rh/chamadas',
      actions: [
        IconButton(
          icon: const Icon(Icons.add),
          tooltip: 'Nova Chamada',
          onPressed: () => context.push(
            '/construtoras/${widget.construtoraId}/obra/${widget.obraId}/rh/chamadas/nova',
          ),
        ),
      ],
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.playlist_add_check),
        label: const Text('Nova Chamada'),
        onPressed: () => context.push(
          '/construtoras/${widget.construtoraId}/obra/${widget.obraId}/rh/chamadas/nova',
        ),
      ),
      child: Column(
        children: [
          // Barra de Filtros
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'todas', label: Text('Todas')),
                      ButtonSegment(
                        value: 'confirmada',
                        label: Text('Confirmadas'),
                      ),
                      ButtonSegment(
                        value: 'retificada',
                        label: Text('Retificadas'),
                      ),
                    ],
                    selected: {_statusFilter},
                    onSelectionChanged: (set) {
                      setState(() {
                        _statusFilter = set.first;
                      });
                    },
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: chamadasAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, st) =>
                  Center(child: Text('Erro ao carregar chamadas: $e')),
              data: (chamadas) {
                final filtered = chamadas.where((c) {
                  if (_statusFilter == 'todas') return c.status != 'cancelada';
                  return c.status == _statusFilter;
                }).toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.fact_check_outlined,
                            size: 64,
                            color: colorScheme.outline,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Nenhuma chamada diária registrada.',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Inicie o registro de presença da equipe para apropriar a mão de obra nos lotes.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.outline,
                            ),
                          ),
                          const SizedBox(height: 24),
                          FilledButton.icon(
                            icon: const Icon(Icons.add),
                            label: const Text('Lançar Chamada de Hoje'),
                            onPressed: () => context.push(
                              '/construtoras/${widget.construtoraId}/obra/${widget.obraId}/rh/chamadas/nova',
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final chamada = filtered[index];
                    return _ChamadaCard(
                      chamada: chamada,
                      onTap: () => context.push(
                        '/construtoras/${widget.construtoraId}/obra/${widget.obraId}/rh/chamadas/${chamada.id}',
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ChamadaCard extends StatelessWidget {
  final ChamadaDiaria chamada;
  final VoidCallback onTap;

  const _ChamadaCard({required this.chamada, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sigo = context.sigoTheme;
    final colorScheme = theme.colorScheme;

    DateTime? parsedDate = DateTime.tryParse(chamada.date);
    final dateDisplay = parsedDate != null
        ? DateFormat('dd/MM/yyyy (EEE)', 'pt_BR').format(parsedDate)
        : chamada.date;

    final isRetificada = chamada.status == 'retificada';

    return Card(
      color: sigo.surfaceRaised,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: sigo.borderHairline),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today,
                        size: 18,
                        color: sigo.actionBlue,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        dateDisplay,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      if (isRetificada) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: sigo.lotPausedBg,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: sigo.lotPausedInk.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.history_edu,
                                size: 13,
                                color: sigo.lotPausedInk,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Retificada v${chamada.versaoAuditoria}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: sigo.lotPausedInk,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                      ] else ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: sigo.lotOnTimeBg,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: sigo.lotOnTimeInk.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.verified_outlined,
                                size: 13,
                                color: sigo.lotOnTimeInk,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Fechada',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: sigo.lotOnTimeInk,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      IconButton(
                        icon: const Icon(Icons.history, size: 20),
                        tooltip: 'Trilha de Auditoria',
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (ctx) =>
                                ChamadaAuditTimelineDialog(chamada: chamada),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),

              Text(
                chamada.teamName != null
                    ? 'Equipe: ${chamada.teamName}'
                    : 'Equipe: Geral do Loteamento',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              if (isRetificada && chamada.retificadoPor != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Última alteração: ${chamada.retificadoPor} '
                  '(${chamada.motivoRetificacao ?? "sem motivo"})',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontStyle: FontStyle.italic,
                    color: sigo.lotPausedInk,
                  ),
                ),
              ],
              const SizedBox(height: 12),

              // Badges de Presença
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  _Badge(
                    label: '${chamada.presentCount} presentes',
                    bgColor: sigo.lotOnTimeBg,
                    inkColor: sigo.lotOnTimeInk,
                    icon: Icons.check,
                  ),
                  if (chamada.meioPeriodoCount > 0)
                    _Badge(
                      label: '${chamada.meioPeriodoCount} meio-período',
                      bgColor: sigo.lotPausedBg,
                      inkColor: sigo.lotPausedInk,
                      icon: Icons.schedule,
                    ),
                  if (chamada.faltaCount > 0)
                    _Badge(
                      label: '${chamada.faltaCount} faltas',
                      bgColor: sigo.lotDelayedBg,
                      inkColor: sigo.lotDelayedInk,
                      icon: Icons.close,
                    ),
                  _Badge(
                    label: '${chamada.totalWorkers} total',
                    bgColor: sigo.surfaceElevated,
                    inkColor: sigo.inkSecondary,
                    icon: Icons.groups,
                  ),
                ],
              ),
              if (chamada.totalDayCostCents > 0) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      Icons.payments_outlined,
                      size: 16,
                      color: sigo.infoInk,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Custo Mão de Obra: ${chamada.formattedTotalCost}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: sigo.infoInk,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (chamada.lotCostSummaries.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Text(
                        '• ${chamada.lotCostSummaries.length} lote(s)',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color inkColor;
  final IconData icon;

  const _Badge({
    required this.label,
    required this.bgColor,
    required this.inkColor,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: inkColor.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: inkColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: inkColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
