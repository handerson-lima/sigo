import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../design_system/sigo_theme.dart';
import 'operation_queue.dart';
import 'sync_engine.dart';

/// Provider reativo da lista completa de itens da fila de operações do dispositivo.
final syncQueueStreamProvider = StreamProvider<List<Map<String, dynamic>>>((
  ref,
) {
  try {
    if (WidgetsBinding.instance.runtimeType.toString().contains('Test')) {
      return Stream.fromFuture(OperationQueue.instance.list());
    }
  } catch (_) {}
  return OperationQueue.instance.watch();
});

/// Modelo resumido do estado da sincronização para apresentação visual.
class SyncSummary {
  final bool isOnline;
  final SyncEngineStatus engineStatus;
  final int pendingCount;
  final int failedCount;
  final int alertCount; // conflict ou authorization_rejected
  final String? lastError;

  const SyncSummary({
    required this.isOnline,
    required this.engineStatus,
    required this.pendingCount,
    required this.failedCount,
    required this.alertCount,
    this.lastError,
  });

  bool get isSyncing => engineStatus == SyncEngineStatus.syncing;

  bool get hasAlert => alertCount > 0;
  bool get hasFailed =>
      failedCount > 0 || engineStatus == SyncEngineStatus.error;
  bool get isOffline => !isOnline || engineStatus == SyncEngineStatus.offline;
  bool get isSynced =>
      isOnline && !isSyncing && !hasAlert && !hasFailed && pendingCount == 0;
}

/// Provider computado que agrega o estado do SyncEngine e a fila local.
final syncSummaryProvider = Provider<SyncSummary>((ref) {
  final engine = ref.watch(syncEngineProvider);
  final queueAsync = ref.watch(syncQueueStreamProvider);
  final queueItems = queueAsync.value ?? [];

  int pending = 0;
  int failed = 0;
  int alert = 0;

  for (final item in queueItems) {
    final state = item['state'] as String?;
    if (state == 'pending' || state == 'syncing') {
      pending++;
    } else if (state == 'failed') {
      failed++;
    } else if (state == 'conflict' || state == 'authorization_rejected') {
      alert++;
    }
  }

  return SyncSummary(
    isOnline: engine.isOnline,
    engineStatus: engine.status,
    pendingCount: pending,
    failedCount: failed,
    alertCount: alert,
    lastError: engine.lastError,
  );
});

/// Componente visual reativo que exibe o status de conectividade e sincronização no app bar.
class SyncIndicator extends ConsumerStatefulWidget {
  final String? construtoraId;
  final String? obraId;
  final bool compact;

  const SyncIndicator({
    super.key,
    this.construtoraId,
    this.obraId,
    this.compact = false,
  });

  @override
  ConsumerState<SyncIndicator> createState() => _SyncIndicatorState();
}

class _SyncIndicatorState extends ConsumerState<SyncIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _rotationController;

  @override
  void initState() {
    super.initState();
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
  }

  @override
  void dispose() {
    _rotationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sigo = context.sigoTheme;
    final summary = ref.watch(syncSummaryProvider);

    if (summary.isSyncing) {
      if (!_rotationController.isAnimating) {
        _rotationController.repeat();
      }
    } else {
      if (_rotationController.isAnimating) {
        _rotationController.stop();
        _rotationController.reset();
      }
    }

    Color iconColor;
    Color bgColor;
    IconData iconData;
    String label;
    String tooltip;
    int? badgeCount;

    if (summary.hasAlert) {
      iconColor = sigo.lotDelayedInk;
      bgColor = sigo.isDark ? sigo.surfaceElevated : sigo.lotDelayedBg;
      iconData = Icons.warning_amber_rounded;
      label = 'Atenção';
      tooltip = 'Atenção: registros com conflito ou acesso revogado';
      badgeCount = summary.alertCount;
    } else if (summary.hasFailed) {
      iconColor = sigo.lotPausedInk;
      bgColor = sigo.isDark ? sigo.surfaceElevated : sigo.lotPausedBg;
      iconData = Icons.sync_problem;
      label = 'Falha';
      tooltip = 'Falha na sincronização';
      badgeCount = summary.failedCount > 0 ? summary.failedCount : null;
    } else if (summary.isOffline) {
      iconColor = summary.pendingCount > 0
          ? (sigo.isDark ? sigo.focusSidebar : sigo.lotPausedInk)
          : sigo.inkDisabled;
      bgColor = sigo.isDark
          ? sigo.surfaceElevated
          : (summary.pendingCount > 0 ? sigo.lotPausedBg : sigo.surfaceElevated);
      iconData = Icons.cloud_off;
      label = summary.pendingCount > 0
          ? 'Offline (${summary.pendingCount})'
          : 'Offline';
      tooltip = summary.pendingCount > 0
          ? 'Offline: ${summary.pendingCount} registro(s) salvo(s) neste dispositivo'
          : 'Modo offline';
      badgeCount = summary.pendingCount > 0 ? summary.pendingCount : null;
    } else if (summary.isSyncing) {
      iconColor = sigo.isDark ? sigo.brandBlue : sigo.lotCompleteInk;
      bgColor = sigo.isDark ? sigo.surfaceElevated : sigo.infoBg;
      iconData = Icons.sync;
      label = 'Sincronizando...';
      tooltip = 'Sincronizando dados com o servidor...';
      badgeCount = summary.pendingCount > 0 ? summary.pendingCount : null;
    } else {
      iconColor = sigo.lotOnTimeInk;
      bgColor = sigo.isDark ? sigo.surfaceElevated : sigo.lotOnTimeBg;
      iconData = Icons.cloud_done;
      label = 'Sincronizado';
      tooltip = 'Online: todos os registros estão sincronizados';
      badgeCount = null;
    }

    final badgeTextColor = sigo.isDark ? sigo.surfaceBase : sigo.surfaceRaised;

    return Tooltip(
      message: tooltip,
      child: InkWell(
        key: const Key('sync-indicator'),
        borderRadius: BorderRadius.circular(20),
        onTap: () => showSyncStatusDialog(
          context: context,
          ref: ref,
          construtoraId: widget.construtoraId,
          obraId: widget.obraId,
        ),
        child: Container(
          height: 34,
          padding: EdgeInsets.symmetric(
            horizontal: widget.compact ? 8 : 10,
            vertical: 4,
          ),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: iconColor.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              summary.isSyncing
                  ? RotationTransition(
                      turns: _rotationController,
                      child: Icon(
                        iconData,
                        key: const Key('sync-indicator-icon'),
                        size: 18,
                        color: iconColor,
                      ),
                    )
                  : Icon(
                      iconData,
                      key: const Key('sync-indicator-icon'),
                      size: 18,
                      color: iconColor,
                    ),
              if (!widget.compact) ...[
                const SizedBox(width: 6),
                Text(
                  label,
                  key: const Key('sync-indicator-label'),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: iconColor,
                  ),
                ),
              ],
              if (badgeCount != null && badgeCount > 0) ...[
                const SizedBox(width: 6),
                Container(
                  key: const Key('sync-indicator-badge'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: iconColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$badgeCount',
                    style: TextStyle(
                      color: badgeTextColor,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Diálogo de detalhes e controle da sincronização
Future<void> showSyncStatusDialog({
  required BuildContext context,
  required WidgetRef ref,
  String? construtoraId,
  String? obraId,
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return Consumer(
        builder: (context, ref, _) {
          final sigo = context.sigoTheme;
          final summary = ref.watch(syncSummaryProvider);
          final engine = ref.watch(syncEngineProvider);

          String statusTitle;
          String statusDescription;
          Color statusColor;
          IconData statusIcon;

          if (summary.hasAlert) {
            statusTitle = 'Revisão Necessária';
            statusDescription = 'Existem registros locais que requerem revisão administrativa ou tiveram permissão recusada. Os dados permanecem preservados no seu dispositivo.';
            statusColor = sigo.danger;
            statusIcon = Icons.warning_amber_rounded;
          } else if (summary.hasFailed) {
            statusTitle = 'Falha no Envio';
            statusDescription = 'Ocorreu uma falha na tentativa de envio dos dados. Verifique sua conexão e tente novamente.';
            statusColor = sigo.lotPausedInk;
            statusIcon = Icons.sync_problem;
          } else if (summary.isOffline) {
            statusTitle = 'Modo Offline';
            statusDescription = summary.pendingCount > 0
                ? 'Você está desconectado. Há ${summary.pendingCount} operação(ões) salva(s) localmente neste dispositivo e prontas para envio automático assim que a conexão retornar.'
                : 'Você está desconectado. As alterações feitas serão armazenadas com segurança no dispositivo.';
            statusColor = summary.pendingCount > 0
                ? sigo.lotPausedInk
                : sigo.inkSecondary;
            statusIcon = Icons.cloud_off;
          } else if (summary.isSyncing) {
            statusTitle = 'Sincronizando';
            statusDescription = 'Transmitindo registros locais para o servidor em segundo plano...';
            statusColor = sigo.actionBlue;
            statusIcon = Icons.sync;
          } else {
            statusTitle = 'Tudo Sincronizado';
            statusDescription = 'Sua conexão está ativa e todos os registros deste dispositivo estão sincronizados com a nuvem.';
            statusColor = sigo.lotOnTimeInk;
            statusIcon = Icons.cloud_done;
          }

          return AlertDialog(
            key: const Key('sync-status-dialog'),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                Icon(statusIcon, color: statusColor, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    statusTitle,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    statusDescription,
                    style: TextStyle(fontSize: 14, color: sigo.inkPrimary),
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 8),
                  _buildStatusRow(
                    sigo: sigo,
                    label: 'Conexão',
                    value: summary.isOnline ? 'Online' : 'Offline',
                    valueColor: summary.isOnline
                        ? sigo.lotOnTimeInk
                        : sigo.inkSecondary,
                  ),
                  _buildStatusRow(
                    sigo: sigo,
                    label: 'Operações locais pendentes',
                    value: '${summary.pendingCount}',
                  ),
                  if (summary.failedCount > 0)
                    _buildStatusRow(
                      sigo: sigo,
                      label: 'Operações com falha',
                      value: '${summary.failedCount}',
                      valueColor: sigo.lotPausedInk,
                    ),
                  if (summary.alertCount > 0)
                    _buildStatusRow(
                      sigo: sigo,
                      label: 'Requerem atenção',
                      value: '${summary.alertCount}',
                      valueColor: sigo.danger,
                    ),
                  if (summary.lastError != null &&
                      summary.lastError!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Último aviso: ${summary.lastError}',
                      style: TextStyle(
                        fontSize: 12,
                        color: sigo.danger,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              if (construtoraId != null && construtoraId.isNotEmpty)
                TextButton.icon(
                  key: const Key('view-queue-button'),
                  icon: const Icon(Icons.list_alt, size: 18),
                  label: const Text('Ver fila local'),
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                    if (obraId != null && obraId.isNotEmpty) {
                      context.go(
                        '/construtoras/$construtoraId/obra/$obraId/diarios/sync',
                      );
                    } else {
                      context.go('/construtoras/$construtoraId/sync');
                    }
                  },
                ),
              ElevatedButton.icon(
                key: const Key('sync-now-button'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: sigo.actionBlue,
                  foregroundColor: sigo.onAccent,
                ),
                icon: const Icon(Icons.sync, size: 18),
                label: const Text('Sincronizar agora'),
                onPressed: summary.isSyncing
                    ? null
                    : () async {
                        Navigator.of(dialogContext).pop();
                        await engine.syncNow(
                          construtoraId: construtoraId,
                          obraId: obraId,
                        );
                      },
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Fechar'),
              ),
            ],
          );
        },
      );
    },
  );
}

Widget _buildStatusRow({
  required SigoThemeExtension sigo,
  required String label,
  required String value,
  Color? valueColor,
}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 13, color: sigo.inkSecondary),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: valueColor ?? sigo.inkPrimary,
          ),
        ),
      ],
    ),
  );
}
