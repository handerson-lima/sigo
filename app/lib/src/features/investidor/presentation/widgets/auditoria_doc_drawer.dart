import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../authentication/data/auth_repository.dart';
import '../../application/investidor_providers.dart';
import '../../domain/investidor_models.dart';
import '../utils/url_opener.dart';

/// Painel lateral/modal administrativo para auditoria de documentos `em_analise`.
class AuditoriaDocDrawer extends ConsumerStatefulWidget {
  final String construtoraId;
  final DocumentoInvestidor? documentoInicial;
  final Future<String> Function(String path)? resolveUrlOverride;
  final Future<void> Function(String url)? onOpenUrl;
  final VoidCallback? onClose;

  const AuditoriaDocDrawer({
    super.key,
    required this.construtoraId,
    this.documentoInicial,
    this.resolveUrlOverride,
    this.onOpenUrl,
    this.onClose,
  });

  /// Abre a auditoria como painel lateral direito em telas largas e bottom sheet no mobile.
  static Future<void> show(
    BuildContext context, {
    required String construtoraId,
    DocumentoInvestidor? documentoInicial,
    Future<String> Function(String path)? resolveUrlOverride,
    Future<void> Function(String url)? onOpenUrl,
  }) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= 720) {
      return showGeneralDialog<void>(
        context: context,
        barrierDismissible: true,
        barrierLabel: 'Fechar auditoria de documentos',
        barrierColor: Colors.black54,
        transitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (dialogContext, _, _) {
          final panelWidth = math.min(540.0, width * 0.92);
          return Align(
            alignment: Alignment.centerRight,
            child: Material(
              elevation: 16,
              color: Theme.of(dialogContext).colorScheme.surface,
              child: SafeArea(
                child: SizedBox(
                  width: panelWidth,
                  height: double.infinity,
                  child: AuditoriaDocDrawer(
                    construtoraId: construtoraId,
                    documentoInicial: documentoInicial,
                    resolveUrlOverride: resolveUrlOverride,
                    onOpenUrl: onOpenUrl,
                    onClose: () => Navigator.of(dialogContext).maybePop(),
                  ),
                ),
              ),
            ),
          );
        },
        transitionBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(1, 0),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          );
        },
      );
    }

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) {
        return FractionallySizedBox(
          heightFactor: 0.92,
          child: AuditoriaDocDrawer(
            construtoraId: construtoraId,
            documentoInicial: documentoInicial,
            resolveUrlOverride: resolveUrlOverride,
            onOpenUrl: onOpenUrl,
            onClose: () => Navigator.of(sheetContext).maybePop(),
          ),
        );
      },
    );
  }

  @override
  ConsumerState<AuditoriaDocDrawer> createState() => _AuditoriaDocDrawerState();
}

class _AuditoriaDocDrawerState extends ConsumerState<AuditoriaDocDrawer> {
  final TextEditingController _motivoController = TextEditingController();

  String? _selectedDocId;
  String? _lastResolvedDocId;
  String? _motivoError;
  bool _isSubmitting = false;

  String? _loadedStoragePath;
  bool _loadingUrl = false;
  String? _resolvedUrl;
  String? _urlError;

  @override
  void initState() {
    super.initState();
    _selectedDocId = widget.documentoInicial?.id;
    _lastResolvedDocId = _selectedDocId;
  }

  @override
  void didUpdateWidget(covariant AuditoriaDocDrawer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.documentoInicial?.id != oldWidget.documentoInicial?.id &&
        widget.documentoInicial != null) {
      _selectedDocId = widget.documentoInicial!.id;
      _lastResolvedDocId = _selectedDocId;
      _motivoController.clear();
      _motivoError = null;
    }
  }

  @override
  void dispose() {
    _motivoController.dispose();
    super.dispose();
  }

  void _closeDrawer() {
    if (widget.onClose != null) {
      widget.onClose!();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _showFeedback(String message, {bool isError = false}) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final colorScheme = Theme.of(context).colorScheme;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? colorScheme.error : null,
        ),
      );
  }

  DocumentoInvestidor _resolveSelectedDoc(List<DocumentoInvestidor> docs) {
    final targetId = _selectedDocId;
    if (targetId != null) {
      for (final doc in docs) {
        if (doc.id == targetId) return doc;
      }
    }
    return docs.first;
  }

  void _scheduleUrlLoad(String storagePath, {bool force = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadDocumentUrl(storagePath, force: force);
    });
  }

  Future<void> _loadDocumentUrl(String storagePath, {bool force = false}) async {
    if (!force &&
        _loadedStoragePath == storagePath &&
        (_loadingUrl || _resolvedUrl != null || _urlError != null)) {
      return;
    }

    setState(() {
      _loadedStoragePath = storagePath;
      _loadingUrl = true;
      _resolvedUrl = null;
      _urlError = null;
    });

    try {
      final override = widget.resolveUrlOverride;
      final url = override != null
          ? await override(storagePath)
          : await ref
                .read(investidorRepositoryProvider)
                .getDownloadUrl(storagePath);
      if (!mounted || _loadedStoragePath != storagePath) return;
      setState(() {
        _loadingUrl = false;
        _resolvedUrl = url;
        _urlError = url.trim().isEmpty
            ? 'Link de visualização indisponível.'
            : null;
      });
    } catch (_) {
      if (!mounted || _loadedStoragePath != storagePath) return;
      setState(() {
        _loadingUrl = false;
        _resolvedUrl = null;
        _urlError = 'Não foi possível carregar o arquivo para visualização.';
      });
    }
  }

  void _selectDocument(DocumentoInvestidor doc) {
    if (_isSubmitting || _selectedDocId == doc.id) return;
    setState(() {
      _selectedDocId = doc.id;
      _lastResolvedDocId = doc.id;
      _motivoController.clear();
      _motivoError = null;
    });
  }

  String? _findNextDocId(String currentId, List<DocumentoInvestidor> fila) {
    final remaining = fila.where((item) => item.id != currentId).toList();
    if (remaining.isEmpty) return null;
    final currentIndex = fila.indexWhere((item) => item.id == currentId);
    if (currentIndex >= 0 && currentIndex + 1 < fila.length) {
      return fila[currentIndex + 1].id;
    }
    return remaining.first.id;
  }

  Future<void> _aprovarDocumento(
    DocumentoInvestidor doc,
    List<DocumentoInvestidor> fila,
  ) async {
    if (_isSubmitting) return;

    final reviewerUid =
        ref.read(authStateChangesProvider).value?.uid.trim() ?? '';
    if (reviewerUid.isEmpty) {
      _showFeedback(
        'Sessão expirada. Faça login novamente.',
        isError: true,
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final ok = await ref
          .read(investidorActionControllerProvider.notifier)
          .revisarDocumento(
            documentoId: doc.id,
            novoStatus: StatusDoc.aprovado,
            reviewerUid: reviewerUid,
          );

      if (!mounted) return;
      if (ok) {
        final currentDocs =
            ref
                .read(adminDocumentosEmAnaliseProvider(widget.construtoraId))
                .value ??
            fila;
        final nextDocId = _findNextDocId(doc.id, currentDocs);
        _motivoController.clear();
        setState(() {
          _isSubmitting = false;
          _motivoError = null;
          _selectedDocId = nextDocId;
          _lastResolvedDocId = nextDocId;
        });
        _showFeedback('Documento aprovado com sucesso.');
        if (nextDocId == null) {
          _closeDrawer();
        }
      } else {
        setState(() {
          _isSubmitting = false;
        });
        final error = ref.read(investidorActionControllerProvider).error;
        _showFeedback(
          error?.toString() ?? 'Não foi possível aprovar o documento.',
          isError: true,
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
      });
      _showFeedback(
        'Erro ao aprovar documento: $e',
        isError: true,
      );
    }
  }

  Future<void> _rejeitarDocumento(
    DocumentoInvestidor doc,
    List<DocumentoInvestidor> fila,
  ) async {
    if (_isSubmitting) return;

    final motivo = _motivoController.text.trim();
    if (motivo.isEmpty) {
      setState(() {
        _motivoError = 'Informe o motivo da rejeição.';
      });
      return;
    }
    if (motivo.length > 1000) {
      setState(() {
        _motivoError =
            'O motivo da rejeição deve ter no máximo 1000 caracteres.';
      });
      return;
    }

    final reviewerUid =
        ref.read(authStateChangesProvider).value?.uid.trim() ?? '';
    if (reviewerUid.isEmpty) {
      _showFeedback(
        'Sessão expirada. Faça login novamente.',
        isError: true,
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final ok = await ref
          .read(investidorActionControllerProvider.notifier)
          .revisarDocumento(
            documentoId: doc.id,
            novoStatus: StatusDoc.rejeitado,
            reviewerUid: reviewerUid,
            motivoRejeicao: motivo,
          );

      if (!mounted) return;
      if (ok) {
        final currentDocs =
            ref
                .read(adminDocumentosEmAnaliseProvider(widget.construtoraId))
                .value ??
            fila;
        final nextDocId = _findNextDocId(doc.id, currentDocs);
        _motivoController.clear();
        setState(() {
          _isSubmitting = false;
          _motivoError = null;
          _selectedDocId = nextDocId;
          _lastResolvedDocId = nextDocId;
        });
        _showFeedback('Documento rejeitado com sucesso.');
        if (nextDocId == null) {
          _closeDrawer();
        }
      } else {
        setState(() {
          _isSubmitting = false;
        });
        final error = ref.read(investidorActionControllerProvider).error;
        _showFeedback(
          error?.toString() ?? 'Não foi possível rejeitar o documento.',
          isError: true,
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
      });
      _showFeedback(
        'Erro ao rejeitar documento: $e',
        isError: true,
      );
    }
  }

  Future<void> _copiarLink(String url) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (!mounted) return;
    _showFeedback('Link copiado para a área de transferência.');
  }

  Future<void> _abrirUrl(String url) async {
    if (widget.onOpenUrl != null) {
      await widget.onOpenUrl!(url);
      return;
    }
    final opened = openUrlInNewTab(url);
    if (!opened) {
      await Clipboard.setData(ClipboardData(text: url));
      if (!mounted) return;
      _showFeedback(
        'Abertura direta indisponível neste dispositivo. Link copiado para a área de transferência.',
      );
    }
  }

  static bool _isImageFile(DocumentoInvestidor doc) {
    final candidates = [
      doc.nomeArquivo.trim().toLowerCase(),
      doc.storagePath.trim().toLowerCase(),
    ];
    for (final name in candidates) {
      if (name.endsWith('.jpg') ||
          name.endsWith('.jpeg') ||
          name.endsWith('.png') ||
          name.endsWith('.webp')) {
        return true;
      }
    }
    return false;
  }

  static String _formatDateTime(DateTime dateTime) {
    final local = dateTime.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final year = local.year.toString().padLeft(4, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/$year $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(authStateChangesProvider);
    final docsAsync = ref.watch(
      adminDocumentosEmAnaliseProvider(widget.construtoraId),
    );
    final investidoresAsync = ref.watch(
      adminInvestidoresProvider(widget.construtoraId),
    );
    final actionState = ref.watch(investidorActionControllerProvider);
    final isSubmitting = _isSubmitting || actionState.isLoading;

    final investidoresPorUid = <String, InvestidorProfile>{
      for (final inv in investidoresAsync.value ?? const <InvestidorProfile>[])
        inv.uid: inv,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(context, docsAsync.value?.length ?? 0),
        const Divider(height: 1),
        Expanded(
          child: docsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => _buildErrorState(
              context,
              'Erro ao carregar documentos em análise: $error',
            ),
            data: (docs) {
              if (docs.isEmpty) {
                return _buildEmptyState(context);
              }

              final selectedDoc = _resolveSelectedDoc(docs);
              if (_lastResolvedDocId != selectedDoc.id) {
                final hadPreviousDoc = _lastResolvedDocId != null;
                _lastResolvedDocId = selectedDoc.id;
                if (hadPreviousDoc) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted) return;
                    if (_lastResolvedDocId == selectedDoc.id) {
                      _motivoController.clear();
                      if (_motivoError != null) {
                        setState(() => _motivoError = null);
                      }
                    }
                  });
                }
              }
              final currentIndex = docs.indexWhere(
                (item) => item.id == selectedDoc.id,
              );
              final investidor = investidoresPorUid[selectedDoc.investidorId];

              if (selectedDoc.storagePath != _loadedStoragePath) {
                _scheduleUrlLoad(selectedDoc.storagePath);
              }

              final isResolvingUrl =
                  _loadingUrl || selectedDoc.storagePath != _loadedStoragePath;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildQueueSelector(
                    context,
                    docs: docs,
                    selectedDoc: selectedDoc,
                    currentIndex: currentIndex < 0 ? 0 : currentIndex,
                    investidoresPorUid: investidoresPorUid,
                    isSubmitting: isSubmitting,
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildInvestidorCard(
                            context,
                            selectedDoc: selectedDoc,
                            investidor: investidor,
                          ),
                          const SizedBox(height: 12),
                          _buildDocumentoMetadataCard(
                            context,
                            selectedDoc: selectedDoc,
                          ),
                          const SizedBox(height: 12),
                          _buildPreviewSection(
                            context,
                            selectedDoc: selectedDoc,
                            isResolvingUrl: isResolvingUrl,
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _motivoController,
                            enabled: !isSubmitting,
                            maxLines: 3,
                            minLines: 2,
                            decoration: InputDecoration(
                              labelText: 'Motivo da rejeição',
                              hintText:
                                  'Descreva o motivo caso o documento precise ser reenviado',
                              errorText: _motivoError,
                              border: const OutlineInputBorder(),
                            ),
                            onChanged: (_) {
                              if (_motivoError != null) {
                                setState(() => _motivoError = null);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  _buildActionBar(
                    context,
                    selectedDoc: selectedDoc,
                    docs: docs,
                    isSubmitting: isSubmitting,
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(BuildContext context, int queueCount) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      child: Row(
        children: [
          Icon(Icons.fact_check_outlined, color: theme.colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Auditoria de Documentos',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (queueCount > 0)
                  Text(
                    '$queueCount ${queueCount == 1 ? 'documento pendente' : 'documentos pendentes'}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Fechar',
            onPressed: _closeDrawer,
            icon: const Icon(Icons.close),
          ),
        ],
      ),
    );
  }

  Widget _buildQueueSelector(
    BuildContext context, {
    required List<DocumentoInvestidor> docs,
    required DocumentoInvestidor selectedDoc,
    required int currentIndex,
    required Map<String, InvestidorProfile> investidoresPorUid,
    required bool isSubmitting,
  }) {
    final theme = Theme.of(context);
    final hasMultiple = docs.length > 1;
    final canNavigate = hasMultiple && !isSubmitting;

    return Container(
      color: theme.colorScheme.surfaceContainerLowest,
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Fila de análise (${currentIndex + 1}/${docs.length})',
                  style: theme.textTheme.labelLarge,
                ),
              ),
              IconButton(
                tooltip: 'Documento anterior',
                onPressed: canNavigate
                    ? () {
                        final prevIndex =
                            (currentIndex - 1 + docs.length) % docs.length;
                        _selectDocument(docs[prevIndex]);
                      }
                    : null,
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                tooltip: 'Próximo documento',
                onPressed: canNavigate
                    ? () {
                        final nextIndex = (currentIndex + 1) % docs.length;
                        _selectDocument(docs[nextIndex]);
                      }
                    : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: docs.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final doc = docs[index];
                final invName = investidoresPorUid[doc.investidorId]?.nome;
                final label = invName != null && invName.isNotEmpty
                    ? '${doc.tipo.label} · $invName'
                    : doc.tipo.label;
                return ChoiceChip(
                  label: Text(label, overflow: TextOverflow.ellipsis),
                  selected: doc.id == selectedDoc.id,
                  onSelected: isSubmitting ? null : (_) => _selectDocument(doc),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInvestidorCard(
    BuildContext context, {
    required DocumentoInvestidor selectedDoc,
    required InvestidorProfile? investidor,
  }) {
    final theme = Theme.of(context);
    final nome = (investidor?.nome.isNotEmpty ?? false)
        ? investidor!.nome
        : 'Investidor (${selectedDoc.investidorId})';
    final cpf = (investidor?.cpf.isNotEmpty ?? false)
        ? 'CPF: ${investidor!.cpf}'
        : 'CPF não informado';

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: theme.colorScheme.primaryContainer,
              foregroundColor: theme.colorScheme.onPrimaryContainer,
              child: const Icon(Icons.person_outline),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nome,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(cpf, style: theme.textTheme.bodySmall),
                  if (investidor?.email.isNotEmpty ?? false)
                    Text(
                      investidor!.email,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDocumentoMetadataCard(
    BuildContext context, {
    required DocumentoInvestidor selectedDoc,
  }) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    selectedDoc.tipo.label,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Chip(
                  label: Text(selectedDoc.status.label),
                  backgroundColor: Colors.orange.shade50,
                  labelStyle: TextStyle(
                    color: Colors.orange.shade900,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 6),
            _MetadataRow(
              icon: Icons.insert_drive_file_outlined,
              label: 'Arquivo:',
              value: selectedDoc.nomeArquivo,
            ),
            const SizedBox(height: 4),
            _MetadataRow(
              icon: Icons.schedule_outlined,
              label: 'Enviado em:',
              value: _formatDateTime(selectedDoc.uploadedAt),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewSection(
    BuildContext context, {
    required DocumentoInvestidor selectedDoc,
    required bool isResolvingUrl,
  }) {
    final theme = Theme.of(context);

    if (isResolvingUrl) {
      return Container(
        height: 200,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 12),
              Text('Carregando visualização...'),
            ],
          ),
        ),
      );
    }

    if (_urlError != null || _resolvedUrl == null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.colorScheme.errorContainer),
          color: theme.colorScheme.errorContainer.withValues(alpha: 0.2),
        ),
        child: Column(
          children: [
            Icon(Icons.broken_image_outlined, color: theme.colorScheme.error),
            const SizedBox(height: 8),
            Text(
              _urlError ?? 'Não foi possível carregar o documento.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () =>
                  _loadDocumentUrl(selectedDoc.storagePath, force: true),
              icon: const Icon(Icons.refresh),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      );
    }

    final url = _resolvedUrl!;
    if (_isImageFile(selectedDoc)) {
      return Container(
        constraints: const BoxConstraints(minHeight: 200, maxHeight: 280),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.colorScheme.outlineVariant),
          color: theme.colorScheme.surfaceContainerLowest,
        ),
        clipBehavior: Clip.antiAlias,
        child: Image.network(
          url,
          fit: BoxFit.contain,
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            return const Center(child: CircularProgressIndicator());
          },
          errorBuilder: (context, _, _) => Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.image_not_supported_outlined,
                    size: 36,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Não foi possível exibir a pré-visualização da imagem.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    alignment: WrapAlignment.center,
                    children: [
                      TextButton.icon(
                        onPressed: () => _copiarLink(url),
                        icon: const Icon(Icons.copy, size: 18),
                        label: const Text('Copiar link'),
                      ),
                      TextButton.icon(
                        onPressed: () => _abrirUrl(url),
                        icon: const Icon(Icons.open_in_new, size: 18),
                        label: const Text('Abrir arquivo'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Card(
      margin: EdgeInsets.zero,
      color: theme.colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.picture_as_pdf_outlined,
                  size: 32,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Documento PDF',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        selectedDoc.nomeArquivo,
                        style: theme.textTheme.bodySmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SelectableText(
              url,
              maxLines: 2,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _copiarLink(url),
                  icon: const Icon(Icons.copy, size: 18),
                  label: const Text('Copiar link'),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => _abrirUrl(url),
                  icon: const Icon(Icons.open_in_new, size: 18),
                  label: const Text('Abrir PDF'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionBar(
    BuildContext context, {
    required DocumentoInvestidor selectedDoc,
    required List<DocumentoInvestidor> docs,
    required bool isSubmitting,
  }) {
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: isSubmitting
                    ? null
                    : () => _rejeitarDocumento(selectedDoc, docs),
                style: OutlinedButton.styleFrom(
                  foregroundColor: theme.colorScheme.error,
                  side: BorderSide(color: theme.colorScheme.error),
                ),
                icon: isSubmitting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.close),
                label: const Text('Rejeitar'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                onPressed: isSubmitting
                    ? null
                    : () => _aprovarDocumento(selectedDoc, docs),
                icon: isSubmitting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check),
                label: const Text('Aprovar'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check_circle_outline,
              size: 48,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              'Nenhum documento aguardando análise.',
              style: theme.textTheme.titleSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            if (widget.onClose != null || Navigator.of(context).canPop())
              OutlinedButton(
                onPressed: _closeDrawer,
                child: const Text('Fechar'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(message, textAlign: TextAlign.center),
      ),
    );
  }
}

class _MetadataRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _MetadataRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 6),
        Text(
          '$label ',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w500,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
