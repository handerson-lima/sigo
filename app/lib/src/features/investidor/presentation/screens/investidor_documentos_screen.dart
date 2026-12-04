import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../authentication/data/auth_repository.dart';
import '../../application/investidor_providers.dart';
import '../../data/investidor_repository.dart';
import '../../domain/investidor_models.dart';
import '../utils/url_opener.dart';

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

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Meus Documentos'),
        actions: [
          IconButton(
            tooltip: 'Sair',
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authRepositoryProvider).signOut(),
          ),
        ],
      ),
      body: _buildBody(
        context,
        profileAsync: profileAsync,
        docsAsync: docsAsync,
        aportesAsync: aportesAsync,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 1,
        onDestinationSelected: (index) => _onNavigate(context, index),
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

  void _onNavigate(BuildContext context, int index) {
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
  }

  Widget _buildBody(
    BuildContext context, {
    required AsyncValue<InvestidorProfile?> profileAsync,
    required AsyncValue<List<DocumentoInvestidor>> docsAsync,
    required AsyncValue<List<Aporte>> aportesAsync,
  }) {
    if (profileAsync.isLoading && !profileAsync.hasValue) {
      return const Center(child: CircularProgressIndicator());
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

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SectionHeader(
                title: 'Documentos Pessoais (KYC)',
                subtitle:
                    'Envie seus documentos obrigatórios em JPG, PNG, WebP ou PDF (até 10 MB).',
              ),
              const SizedBox(height: 12),
              if (!isApproved) ...[
                Container(
                  key: const Key('kyc-approval-banner'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: Color(0xFFB45309),
                        size: 20,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'O envio de documentos KYC é liberado após a aprovação do cadastro pela construtora.',
                          style: TextStyle(
                            color: Color(0xFF92400E),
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
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: CircularProgressIndicator()),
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
                                tipo: tipo,
                                investidorId: profile.uid,
                                construtoraId: construtoraId,
                              )
                          : null,
                    ),
                  );
                }),
              const SizedBox(height: 16),
              const _SectionHeader(
                title: 'Contratos dos Meus Aportes',
                subtitle:
                    'Acesse os contratos vinculados aos seus investimentos.',
              ),
              const SizedBox(height: 12),
              if (aportesAsync.isLoading && !aportesAsync.hasValue)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (aportesComContrato.isEmpty &&
                  contratosAssinadosDocs.isEmpty)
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
                        key: key,
                        storagePath: doc.storagePath,
                      ),
                    ),
                  );
                }),
              ],
              const SizedBox(height: 24),
            ],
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

  Future<void> _handleEnviarDocumento({
    required TipoDoc tipo,
    required String investidorId,
    required String construtoraId,
  }) async {
    if (_uploadingTipo != null) return;

    final picked = widget.onPickDocument != null
        ? await widget.onPickDocument!(tipo)
        : await _showDocumentSourceBottomSheet();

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

  Future<PickedDocumentResult?> _showDocumentSourceBottomSheet() async {
    final source = await showModalBottomSheet<_PickSource>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text(
                'Selecionar documento',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text('Escolha como deseja enviar o arquivo'),
            ),
            ListTile(
              leading: const Icon(Icons.upload_file),
              title: const Text('Escolher Arquivo (PDF/Imagem)'),
              onTap: () => Navigator.of(sheetContext).pop(_PickSource.file),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Tirar Foto / Galeria'),
              onTap: () => Navigator.of(sheetContext).pop(_PickSource.image),
            ),
            const SizedBox(height: 8),
          ],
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

  Future<void> _handleAbrirContrato({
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
    await _showContractUrlDialog(url);
  }

  Future<void> _showContractUrlDialog(String url) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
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
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: SelectableText(
                url,
                style: const TextStyle(fontSize: 13),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: theme.textTheme.bodySmall?.copyWith(
            color: const Color(0xFF475569),
          ),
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
    final status = documento?.status ?? StatusDoc.pendente;
    final badge = _StatusBadgeConfig.fromStatus(status);
    final dateFmt = DateFormat('dd/MM/yyyy');

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(_iconForTipo(tipo), color: const Color(0xFF334155)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    tipo.label,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ),
                _StatusBadge(label: badge.label, color: badge.color),
              ],
            ),
            const SizedBox(height: 12),
            if (documento == null || status == StatusDoc.pendente) ...[
              const Text(
                'Nenhum arquivo enviado até o momento.',
                style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: isUploading ? null : onEnviar,
                  icon: isUploading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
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
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFFECACA)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Color(0xFFDC2626),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Motivo da rejeição',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                              color: Color(0xFF991B1B),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            (documento!.motivoRejeicao?.trim().isNotEmpty ??
                                    false)
                                ? documento!.motivoRejeicao!
                                : 'Documento rejeitado na análise. Envie um novo arquivo.',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF7F1D1D),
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
  final Color color;

  const _StatusBadgeConfig({required this.label, required this.color});

  factory _StatusBadgeConfig.fromStatus(StatusDoc status) {
    switch (status) {
      case StatusDoc.pendente:
        return const _StatusBadgeConfig(
          label: 'Pendente',
          color: Color(0xFF64748B),
        );
      case StatusDoc.emAnalise:
        return const _StatusBadgeConfig(
          label: 'Em análise',
          color: Color(0xFFEA580C),
        );
      case StatusDoc.aprovado:
        return const _StatusBadgeConfig(
          label: 'Aprovado',
          color: Color(0xFF16A34A),
        );
      case StatusDoc.rejeitado:
        return const _StatusBadgeConfig(
          label: 'Rejeitado',
          color: Color(0xFFDC2626),
        );
    }
  }
}

class _StatusBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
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
    return Row(
      children: [
        const Icon(
          Icons.insert_drive_file_outlined,
          size: 18,
          color: Color(0xFF475569),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                fileName,
                style: const TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                  color: Color(0xFF0F172A),
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ],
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
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.description_outlined,
                  color: Color(0xFF1E3A8A),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titulo,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitulo,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: isLoading ? null : onAbrir,
                icon: isLoading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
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
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: const Padding(
        padding: EdgeInsets.all(20),
        child: Row(
          children: [
            Icon(Icons.folder_open_outlined, color: Color(0xFF64748B)),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Nenhum contrato vinculado aos seus aportes até o momento.',
                style: TextStyle(color: Color(0xFF475569), fontSize: 13),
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 40, color: Color(0xFFDC2626)),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
            ),
            if (detail != null) ...[
              const SizedBox(height: 6),
              Text(
                detail!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
