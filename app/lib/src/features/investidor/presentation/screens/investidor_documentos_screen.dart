import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../authentication/data/auth_repository.dart';
import '../../application/investidor_providers.dart';
import '../../data/investidor_repository.dart';
import '../../domain/investidor_models.dart';
import '../theme/investidor_theme.dart';
import '../utils/url_opener.dart';
import '../widgets/investidor_portal_shell.dart';

typedef PickedDocumentResult = ({
  String name,
  Uint8List bytes,
  String contentType,
});

typedef DocumentPickerCallback = Future<PickedDocumentResult?> Function(
  TipoDoc tipo,
);

/// Tela do Cofre Documental do Investidor (KYC e Contratos dos Aportes).
class InvestidorDocumentosScreen extends ConsumerStatefulWidget {
  final DocumentPickerCallback? onPickDocument;
  final void Function(String url)? onOpenUrl;

  const InvestidorDocumentosScreen({
    super.key,
    this.onPickDocument,
    this.onOpenUrl,
  });

  @override
  ConsumerState<InvestidorDocumentosScreen> createState() =>
      _InvestidorDocumentosScreenState();
}

class _InvestidorDocumentosScreenState
    extends ConsumerState<InvestidorDocumentosScreen> {
  static const List<TipoDoc> _kycTiposObrigatorios = [
    TipoDoc.cnh,
    TipoDoc.cpf,
    TipoDoc.certidaoCasamento,
  ];

  TipoDoc? _uploadingTipo;
  String? _loadingContractKey;

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(currentInvestidorProfileProvider);
    final docsAsync = ref.watch(meusDocumentosInvestidorProvider);
    final aportesAsync = ref.watch(meusAportesProvider);

    final nome = profileAsync.value?.nome.trim();
    final nomeExibicao =
        (nome != null && nome.isNotEmpty) ? nome : 'Investidor';

    return InvestidorThemeScope(
      child: Builder(
        builder: (themedContext) {
          return InvestidorPortalShell(
            selectedIndex: 1,
            title: 'Meus Documentos',
            userName: nomeExibicao,
            onSignOut: () => ref.read(authRepositoryProvider).signOut(),
            body: _buildBody(
              themedContext,
              profileAsync: profileAsync,
              docsAsync: docsAsync,
              aportesAsync: aportesAsync,
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody(
    BuildContext context, {
    required AsyncValue<InvestidorProfile?> profileAsync,
    required AsyncValue<List<DocumentoInvestidor>> docsAsync,
    required AsyncValue<List<Aporte>> aportesAsync,
  }) {
    final inv = context.investidorTheme;

    if (profileAsync.isLoading && !profileAsync.hasValue) {
      return Center(
        child: CircularProgressIndicator(color: inv.accentPrimary),
      );
    }
    if (profileAsync.hasError) {
      return _ErrorState(
        message: 'Não foi possível carregar seu perfil.',
        detail: profileAsync.error.toString(),
      );
    }

    final profile = profileAsync.value;
    if (profile == null) {
      return const _ErrorState(
        message: 'Perfil do investidor não encontrado.',
      );
    }

    if (docsAsync.hasError) {
      return _ErrorState(
        message: 'Não foi possível carregar seus documentos.',
        detail: docsAsync.error.toString(),
      );
    }

    if (aportesAsync.hasError) {
      return _ErrorState(
        message: 'Não foi possível carregar seus aportes.',
        detail: aportesAsync.error.toString(),
      );
    }

    final isApproved = profile.statusAprovacao == StatusAprovacao.aprovado;
    final docs = docsAsync.value ?? const <DocumentoInvestidor>[];
    final aportes = aportesAsync.value ?? const <Aporte>[];
    final aportesComContrato = aportes
        .where(
          (a) =>
              a.contratoStoragePath != null &&
              a.contratoStoragePath!.trim().isNotEmpty,
        )
        .toList();
    final contratosAssinadosDocs =
        docs.where((d) => d.tipo == TipoDoc.contratoAssinado).toList();

    final construtoraId = profile.construtoraId.trim().isNotEmpty
        ? profile.construtoraId.trim()
        : (aportes.isNotEmpty ? aportes.first.construtoraId.trim() : '');

    final kycSection = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionHeader(
          title: 'Documentos Pessoais (KYC)',
          subtitle:
              'Envie seus documentos obrigatórios em JPG, PNG, WebP ou PDF (até 10 MB).',
        ),
        const SizedBox(height: 12),
        if (!isApproved) ...[
          Container(
            key: const Key('kyc-approval-banner'),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: inv.warningBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: inv.warningInk.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline,
                  color: inv.warningInk,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'O envio de documentos KYC é liberado após a aprovação do cadastro pela construtora.',
                    style: TextStyle(
                      color: inv.warningInk,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (docsAsync.isLoading && !docsAsync.hasValue)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: CircularProgressIndicator(color: inv.accentPrimary),
            ),
          )
        else
          ..._kycTiposObrigatorios.map((tipo) {
            final docMaisRecente = _encontrarMaisRecente(docs, tipo);
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _KycDocumentoCard(
                tipo: tipo,
                documento: docMaisRecente,
                isUploading: _uploadingTipo == tipo,
                onEnviar: isApproved
                    ? () => _handleEnviarDocumento(
                          context,
                          tipo: tipo,
                          investidorId: profile.uid,
                          construtoraId: construtoraId,
                        )
                    : null,
              ),
            );
          }),
      ],
    );

    final contratosSection = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionHeader(
          title: 'Contratos dos Meus Aportes',
          subtitle: 'Acesse os contratos vinculados aos seus investimentos.',
        ),
        const SizedBox(height: 12),
        if (aportesAsync.isLoading && !aportesAsync.hasValue)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: CircularProgressIndicator(color: inv.accentPrimary),
            ),
          )
        else if (aportesComContrato.isEmpty && contratosAssinadosDocs.isEmpty)
          const _EmptyContratosCard()
        else ...[
          ...aportesComContrato.map((aporte) {
            final key = 'aporte:${aporte.id}';
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _ContratoCard(
                titulo: 'Contrato — ${aporte.loteIdentificacao}',
                subtitulo:
                    'Aporte ${aporte.status.label} • Vencimento ${DateFormat('dd/MM/yyyy').format(aporte.dataVencimento)}',
                isLoading: _loadingContractKey == key,
                onAbrir: () => _handleAbrirContrato(
                  context,
                  key: key,
                  storagePath: aporte.contratoStoragePath!,
                ),
              ),
            );
          }),
          ...contratosAssinadosDocs.map((doc) {
            final key = 'doc:${doc.id}';
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _ContratoCard(
                titulo: doc.nomeArquivo,
                subtitulo:
                    'Contrato Assinado • Enviado em ${DateFormat('dd/MM/yyyy').format(doc.uploadedAt)}',
                isLoading: _loadingContractKey == key,
                onAbrir: () => _handleAbrirContrato(
                  context,
                  key: key,
                  storagePath: doc.storagePath,
                ),
              ),
            );
          }),
        ],
      ],
    );

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isDesktop = constraints.maxWidth >= 900;
                if (isDesktop) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 7, child: kycSection),
                      const SizedBox(width: 24),
                      Expanded(flex: 5, child: contratosSection),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    kycSection,
                    const SizedBox(height: 16),
                    contratosSection,
                    const SizedBox(height: 24),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  DocumentoInvestidor? _encontrarMaisRecente(
    List<DocumentoInvestidor> docs,
    TipoDoc tipo,
  ) {
    DocumentoInvestidor? maisRecente;
    for (final doc in docs) {
      if (doc.tipo != tipo) continue;
      if (maisRecente == null ||
          doc.uploadedAt.isAfter(maisRecente.uploadedAt)) {
        maisRecente = doc;
      }
    }
    return maisRecente;
  }

  Future<void> _handleEnviarDocumento(
    BuildContext themedContext, {
    required TipoDoc tipo,
    required String investidorId,
    required String construtoraId,
  }) async {
    if (_uploadingTipo != null) return;

    final picked = widget.onPickDocument != null
        ? await widget.onPickDocument!(tipo)
        : await _showDocumentSourceBottomSheet(themedContext);

    if (picked == null || !mounted) return;

    try {
      InvestidorRepository.validarArquivoUpload(
        sizeBytes: picked.bytes.lengthInBytes,
        contentType: picked.contentType,
      );
    } on ArgumentError catch (e) {
      _showSnackBar(
        e.message?.toString() ?? 'Arquivo inválido para envio.',
        isError: true,
      );
      return;
    } catch (e) {
      _showSnackBar(e.toString(), isError: true);
      return;
    }

    if (construtoraId.trim().isEmpty) {
      _showSnackBar(
        'Construtora não identificada no cadastro do investidor.',
        isError: true,
      );
      return;
    }

    setState(() => _uploadingTipo = tipo);
    try {
      final ok = await ref
          .read(investidorActionControllerProvider.notifier)
          .enviarDocumentoInvestidor(
            construtoraId: construtoraId,
            investidorId: investidorId,
            tipo: tipo,
            fileName: picked.name,
            bytes: picked.bytes,
            contentType: picked.contentType,
          );

      if (!mounted) return;
      if (ok) {
        _showSnackBar('${tipo.label} enviado para análise com sucesso.');
      } else {
        final err = ref.read(investidorActionControllerProvider).error;
        _showSnackBar(
          err?.toString() ?? 'Não foi possível enviar o documento.',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _uploadingTipo = null);
      }
    }
  }

  Future<PickedDocumentResult?> _showDocumentSourceBottomSheet(
    BuildContext themedContext,
  ) async {
    final activeTheme = Theme.of(themedContext);
    final inv = themedContext.investidorTheme;
    final source = await showModalBottomSheet<_PickSource>(
      context: themedContext,
      backgroundColor: inv.surfaceRaised,
      showDragHandle: true,
      builder: (sheetContext) => Theme(
        data: activeTheme,
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(
                  'Selecionar documento',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: inv.inkPrimary,
                  ),
                ),
                subtitle: Text(
                  'Escolha como deseja enviar o arquivo',
                  style: TextStyle(color: inv.inkSecondary),
                ),
              ),
              ListTile(
                leading: Icon(Icons.upload_file, color: inv.accentPrimary),
                title: Text(
                  'Escolher Arquivo (PDF/Imagem)',
                  style: TextStyle(color: inv.inkPrimary),
                ),
                onTap: () => Navigator.of(sheetContext).pop(_PickSource.file),
              ),
              ListTile(
                leading: Icon(
                  Icons.photo_camera_outlined,
                  color: inv.accentPrimary,
                ),
                title: Text(
                  'Tirar Foto / Galeria',
                  style: TextStyle(color: inv.inkPrimary),
                ),
                onTap: () => Navigator.of(sheetContext).pop(_PickSource.image),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );

    if (source == null) return null;

    if (source == _PickSource.file) {
      try {
        final files = await FilePicker.pickFiles(
          type: FileType.custom,
          allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
        );
        if (files.isEmpty) return null;
        final file = files.first;
        final bytes = await file.readAsBytes();
        return (
          name: file.name,
          bytes: bytes,
          contentType: _deduzirContentType(file.name),
        );
      } catch (e) {
        if (mounted) {
          _showSnackBar(
            'Não foi possível selecionar o arquivo. Verifique as permissões e tente novamente.',
            isError: true,
          );
        }
        return null;
      }
    }

    try {
      final xFile = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (xFile == null) return null;
      final bytes = await xFile.readAsBytes();
      final contentType = xFile.mimeType?.trim().isNotEmpty == true
          ? xFile.mimeType!.trim().toLowerCase()
          : _deduzirContentType(xFile.name);
      return (
        name: xFile.name,
        bytes: bytes,
        contentType: contentType,
      );
    } catch (e) {
      if (mounted) {
        _showSnackBar(
          'Não foi possível acessar a galeria ou câmera. Verifique as permissões e tente novamente.',
          isError: true,
        );
      }
      return null;
    }
  }

  static String _deduzirContentType(String fileName) {
    final lower = fileName.trim().toLowerCase();
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    return '';
  }

  Future<void> _handleAbrirContrato(
    BuildContext themedContext, {
    required String key,
    required String storagePath,
  }) async {
    if (_loadingContractKey != null) return;
    setState(() => _loadingContractKey = key);
    final String url;
    try {
      url = await ref
          .read(investidorRepositoryProvider)
          .getDownloadUrl(storagePath);
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingContractKey = null);
      _showSnackBar(
        'Não foi possível obter o link do contrato: $e',
        isError: true,
      );
      return;
    }

    if (!mounted) return;
    setState(() => _loadingContractKey = null);

    if (widget.onOpenUrl != null) {
      widget.onOpenUrl!(url);
      return;
    }
    if (openUrlInNewTab(url)) return;
    if (!themedContext.mounted) return;
    await _showContractUrlDialog(themedContext, url);
  }

  Future<void> _showContractUrlDialog(BuildContext themedContext, String url) {
    final activeTheme = Theme.of(themedContext);
    final inv = themedContext.investidorTheme;
    return showDialog<void>(
      context: themedContext,
      builder: (dialogContext) => Theme(
        data: activeTheme,
        child: AlertDialog(
          title: const Text('Contrato Disponível'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Copie ou abra o link seguro abaixo para visualizar/baixar o contrato:',
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: inv.surfaceElevated,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: inv.borderHairline),
                ),
                child: SelectableText(
                  url,
                  style: TextStyle(fontSize: 13, color: inv.inkPrimary),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Fechar'),
            ),
            FilledButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: url));
                if (!dialogContext.mounted) return;
                Navigator.of(dialogContext).pop();
                if (!mounted) return;
                _showSnackBar('Link do contrato copiado!');
              },
              icon: const Icon(Icons.copy, size: 18),
              label: const Text('Copiar link'),
            ),
          ],
        ),
      ),
    );
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? const Color(0xFFDC2626) : null,
        ),
      );
  }
}

enum _PickSource { file, image }

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionHeader({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final inv = context.investidorTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: inv.inkPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: theme.textTheme.bodySmall?.copyWith(color: inv.inkSecondary),
        ),
      ],
    );
  }
}

class _KycDocumentoCard extends StatelessWidget {
  final TipoDoc tipo;
  final DocumentoInvestidor? documento;
  final bool isUploading;
  final VoidCallback? onEnviar;

  const _KycDocumentoCard({
    required this.tipo,
    required this.documento,
    required this.isUploading,
    required this.onEnviar,
  });

  @override
  Widget build(BuildContext context) {
    final inv = context.investidorTheme;
    final status = documento?.status ?? StatusDoc.pendente;
    final badge = _StatusBadgeConfig.fromStatus(status, inv);
    final dateFmt = DateFormat('dd/MM/yyyy');

    return Container(
      decoration: BoxDecoration(
        color: inv.surfaceRaised,
        borderRadius: BorderRadius.circular(inv.cardRadius),
        border: Border.all(color: inv.borderHairline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: inv.surfaceElevated,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    _iconForTipo(tipo),
                    size: 20,
                    color: inv.accentPrimary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    tipo.label,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: inv.inkPrimary,
                    ),
                  ),
                ),
                _StatusBadge(
                  label: badge.label,
                  bgColor: badge.bgColor,
                  fgColor: badge.fgColor,
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (documento == null || status == StatusDoc.pendente) ...[
              Text(
                'Nenhum arquivo enviado até o momento.',
                style: TextStyle(color: inv.inkMuted, fontSize: 13),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: isUploading ? null : onEnviar,
                  icon: isUploading
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: inv.onAccent,
                          ),
                        )
                      : const Icon(Icons.upload_outlined, size: 18),
                  label: Text(isUploading ? 'Enviando...' : 'Enviar documento'),
                ),
              ),
            ] else if (status == StatusDoc.emAnalise) ...[
              _FileMetaRow(
                fileName: documento!.nomeArquivo,
                subtitle:
                    'Enviado em ${dateFmt.format(documento!.uploadedAt)}',
              ),
            ] else if (status == StatusDoc.aprovado) ...[
              _FileMetaRow(
                fileName: documento!.nomeArquivo,
                subtitle: 'Documento validado pela equipe',
              ),
            ] else if (status == StatusDoc.rejeitado) ...[
              _FileMetaRow(
                fileName: documento!.nomeArquivo,
                subtitle:
                    'Enviado em ${dateFmt.format(documento!.uploadedAt)}',
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: inv.dangerBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: inv.dangerInk.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.error_outline,
                      color: inv.dangerInk,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Motivo da rejeição',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                              color: inv.dangerInk,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            (documento!.motivoRejeicao?.trim().isNotEmpty ??
                                    false)
                                ? documento!.motivoRejeicao!
                                : 'Documento rejeitado na análise. Envie um novo arquivo.',
                            style: TextStyle(
                              fontSize: 13,
                              color: inv.dangerInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: isUploading ? null : onEnviar,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626),
                    foregroundColor: Colors.white,
                  ),
                  icon: isUploading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.refresh, size: 18),
                  label: Text(
                    isUploading ? 'Enviando...' : 'Reenviar documento',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static IconData _iconForTipo(TipoDoc tipo) {
    switch (tipo) {
      case TipoDoc.cnh:
        return Icons.badge_outlined;
      case TipoDoc.cpf:
        return Icons.credit_card_outlined;
      case TipoDoc.certidaoCasamento:
        return Icons.family_restroom_outlined;
      case TipoDoc.contratoAssinado:
        return Icons.description_outlined;
    }
  }
}

class _StatusBadgeConfig {
  final String label;
  final Color bgColor;
  final Color fgColor;

  const _StatusBadgeConfig({
    required this.label,
    required this.bgColor,
    required this.fgColor,
  });

  factory _StatusBadgeConfig.fromStatus(
    StatusDoc status,
    InvestidorThemeExtension inv,
  ) {
    switch (status) {
      case StatusDoc.pendente:
        return _StatusBadgeConfig(
          label: 'Pendente',
          bgColor: inv.surfaceElevated,
          fgColor: inv.inkSecondary,
        );
      case StatusDoc.emAnalise:
        return _StatusBadgeConfig(
          label: 'Em análise',
          bgColor: inv.warningBg,
          fgColor: inv.warningInk,
        );
      case StatusDoc.aprovado:
        return _StatusBadgeConfig(
          label: 'Aprovado',
          bgColor: inv.positiveBg,
          fgColor: inv.positiveInk,
        );
      case StatusDoc.rejeitado:
        return _StatusBadgeConfig(
          label: 'Rejeitado',
          bgColor: inv.dangerBg,
          fgColor: inv.dangerInk,
        );
    }
  }
}

class _StatusBadge extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color fgColor;

  const _StatusBadge({
    required this.label,
    required this.bgColor,
    required this.fgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: fgColor.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fgColor,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _FileMetaRow extends StatelessWidget {
  final String fileName;
  final String subtitle;

  const _FileMetaRow({required this.fileName, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    final inv = context.investidorTheme;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: inv.isDark ? inv.surfaceElevated : inv.surfaceBase,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: inv.borderHairline),
      ),
      child: Row(
        children: [
          Icon(
            Icons.insert_drive_file_outlined,
            size: 18,
            color: inv.inkSecondary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fileName,
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                    color: inv.inkPrimary,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: inv.inkMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ContratoCard extends StatelessWidget {
  final String titulo;
  final String subtitulo;
  final bool isLoading;
  final VoidCallback onAbrir;

  const _ContratoCard({
    required this.titulo,
    required this.subtitulo,
    required this.isLoading,
    required this.onAbrir,
  });

  @override
  Widget build(BuildContext context) {
    final inv = context.investidorTheme;
    return Container(
      decoration: BoxDecoration(
        color: inv.surfaceRaised,
        borderRadius: BorderRadius.circular(inv.cardRadius),
        border: Border.all(color: inv.borderHairline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: inv.infoBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.description_outlined,
                    color: inv.infoInk,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titulo,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                          color: inv.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitulo,
                        style: TextStyle(
                          fontSize: 12,
                          color: inv.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: isLoading ? null : onAbrir,
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: inv.borderAccent),
                  foregroundColor: inv.accentPrimary,
                ),
                icon: isLoading
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: inv.accentPrimary,
                        ),
                      )
                    : const Icon(Icons.open_in_new, size: 18),
                label: Text(
                  isLoading ? 'Carregando link...' : 'Visualizar / Baixar contrato',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyContratosCard extends StatelessWidget {
  const _EmptyContratosCard();

  @override
  Widget build(BuildContext context) {
    final inv = context.investidorTheme;
    return Container(
      decoration: BoxDecoration(
        color: inv.surfaceRaised,
        borderRadius: BorderRadius.circular(inv.cardRadius),
        border: Border.all(color: inv.borderHairline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Icon(Icons.folder_open_outlined, color: inv.inkMuted),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Nenhum contrato vinculado aos seus aportes até o momento.',
                style: TextStyle(color: inv.inkSecondary, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final String? detail;

  const _ErrorState({required this.message, this.detail});

  @override
  Widget build(BuildContext context) {
    final inv = context.investidorTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 40, color: inv.dangerInk),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 16,
                color: inv.inkPrimary,
              ),
            ),
            if (detail != null) ...[
              const SizedBox(height: 6),
              Text(
                detail!,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: inv.inkMuted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
