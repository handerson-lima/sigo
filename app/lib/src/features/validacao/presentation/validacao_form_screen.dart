import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../common_widgets/sigo_breadcrumbs.dart';
import '../../../common_widgets/sigo_layout.dart';
import '../../../common/services/watermark_service.dart';
import '../../../design_system/sigo_theme.dart';
import '../../authentication/data/auth_repository.dart';
import '../../lotes/data/lote_repository.dart';
import '../data/validacao_repository.dart';
import '../domain/validacao_template.dart';
import '../domain/validacao_vistoria.dart';
import '../routing/validacao_routes.dart';

class ValidacaoFormScreen extends ConsumerStatefulWidget {
  final String construtoraId;
  final String obraId;
  final String loteId;
  final String? validacaoId;
  final String? loteamentoId;
  final String? quadraId;

  const ValidacaoFormScreen({
    super.key,
    required this.construtoraId,
    required this.obraId,
    required this.loteId,
    this.validacaoId,
    this.loteamentoId,
    this.quadraId,
  });

  @override
  ConsumerState<ValidacaoFormScreen> createState() =>
      _ValidacaoFormScreenState();
}

class _ValidacaoFormScreenState extends ConsumerState<ValidacaoFormScreen> {
  bool _carregando = true;
  bool _salvando = false;
  String? _erroCarregamento;

  bool get _isHierarchical =>
      widget.loteamentoId != null &&
      widget.loteamentoId!.isNotEmpty &&
      widget.quadraId != null &&
      widget.quadraId!.isNotEmpty;

  String get _validacoesListRoute => _isHierarchical
      ? ValidacaoPaths.loteNestedValidacoesFor(
          widget.construtoraId,
          widget.loteamentoId!,
          widget.quadraId!,
          widget.loteId,
        )
      : ValidacaoPaths.loteValidacoesFor(
          widget.construtoraId,
          widget.obraId,
          widget.loteId,
        );

  ValidacaoVistoria? _vistoria;
  final TextEditingController _observacoesGeraisController =
      TextEditingController();

  final Map<String, TextEditingController> _obsControllers = {};

  @override
  void initState() {
    super.initState();
    _carregarDados();
  }

  @override
  void dispose() {
    _observacoesGeraisController.dispose();
    for (final c in _obsControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _carregarDados() async {
    setState(() {
      _carregando = true;
      _erroCarregamento = null;
    });

    try {
      if (widget.validacaoId != null) {
        final v = await ref
            .read(validacaoRepositoryProvider)
            .getVistoria(
              widget.construtoraId,
              widget.obraId,
              widget.loteId,
              widget.validacaoId!,
            );
        if (v != null) {
          _vistoria = v;
          _observacoesGeraisController.text = v.observacoesGerais ?? '';
          for (final item in v.itensRespondidos) {
            _obsControllers[item.itemId] = TextEditingController(
              text: item.observacao ?? '',
            );
          }
        } else {
          _erroCarregamento = 'Vistoria não encontrada.';
        }
      }
    } catch (e) {
      _erroCarregamento = 'Erro ao carregar dados: $e';
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  void _iniciarComTemplate(ValidacaoTemplate tpl) {
    final user = ref.read(authRepositoryProvider).currentUser;
    final now = DateTime.now();

    final itens = tpl.itens.map((i) {
      return ItemRespondido(
        itemId: i.id,
        titulo: i.titulo,
        status: ItemConformidadeStatus.conforme,
        observacao: null,
        fotos: const [],
        obrigatorio: i.obrigatorio,
        requerFotoSeReprovado: i.requerFotoSeReprovado,
      );
    }).toList();

    for (final item in itens) {
      _obsControllers[item.itemId] = TextEditingController();
    }

    setState(() {
      _vistoria = ValidacaoVistoria(
        id: const Uuid().v4(),
        construtoraId: widget.construtoraId,
        obraId: widget.obraId,
        loteId: widget.loteId,
        templateId: tpl.id,
        templateTitulo: tpl.titulo,
        disciplina: tpl.disciplina,
        templateVersion: tpl.version,
        status: ValidacaoStatus.pendente,
        inspetorUid: user?.uid ?? 'inspetor_anonimo',
        inspetorNome:
            user?.displayName ?? user?.email ?? 'Inspetor Responsável',
        dataVistoria: now,
        itensRespondidos: itens,
        createdAt: now,
        updatedAt: now,
      );
    });
  }

  void _alterarStatusItem(String itemId, ItemConformidadeStatus novoStatus) {
    if (_vistoria == null) return;
    final novosItens = _vistoria!.itensRespondidos.map((i) {
      if (i.itemId == itemId) {
        return i.copyWith(status: novoStatus);
      }
      return i;
    }).toList();

    setState(() {
      _vistoria = _vistoria!.copyWith(itensRespondidos: novosItens);
    });
  }

  Future<void> _adicionarFoto(ItemRespondido item) async {
    final picker = ImagePicker();
    final xFile = await picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 80,
    );

    if (xFile == null) return;

    setState(() => _salvando = true);

    try {
      final bytes = await xFile.readAsBytes();

      // Aplicar carimbo d'água auditável (watermark)
      final watermarkService = WatermarkService();
      final stampedBytes = await watermarkService.applyWatermark(
        bytes,
        WatermarkMetadata(
          timestamp: DateTime.now(),
          obraNomeOuId: 'Obra: ${widget.obraId} | Lote: ${widget.loteId}',
          responsavelNomeOuUid: _vistoria?.inspetorNome,
        ),
      );

      final fotoId = 'foto_${const Uuid().v4().substring(0, 8)}';
      final urlOuPath = await ref
          .read(validacaoRepositoryProvider)
          .uploadFotoEvidencia(
            construtoraId: widget.construtoraId,
            obraId: widget.obraId,
            loteId: widget.loteId,
            validacaoId: _vistoria!.id,
            fotoId: fotoId,
            imageBytes: stampedBytes,
          );

      final novosItens = _vistoria!.itensRespondidos.map((i) {
        if (i.itemId == item.itemId) {
          final novasFotos = List<String>.from(i.fotos)..add(urlOuPath);
          return i.copyWith(fotos: novasFotos);
        }
        return i;
      }).toList();

      setState(() {
        _vistoria = _vistoria!.copyWith(itensRespondidos: novosItens);
      });

      if (mounted) {
        final sigo = context.sigoTheme;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Evidência fotográfica anexada com carimbo auditável!',
              style: TextStyle(color: sigo.lotOnTimeInk),
            ),
            backgroundColor: sigo.isDark
                ? sigo.surfaceElevated
                : sigo.lotOnTimeBg,
          ),
        );
      }
    } catch (e) {
      // Fallback: se falhar o upload no storage, adiciona como URI simulada/data URL
      final fotoId = 'evidencia_${DateTime.now().millisecondsSinceEpoch}';
      final novosItens = _vistoria!.itensRespondidos.map((i) {
        if (i.itemId == item.itemId) {
          final novasFotos = List<String>.from(i.fotos)..add('local://$fotoId');
          return i.copyWith(fotos: novasFotos);
        }
        return i;
      }).toList();

      setState(() {
        _vistoria = _vistoria!.copyWith(itensRespondidos: novosItens);
      });

      if (mounted) {
        final sigo = context.sigoTheme;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Evidência registrada localmente: $e',
              style: TextStyle(color: sigo.lotPausedInk),
            ),
            backgroundColor: sigo.isDark
                ? sigo.surfaceElevated
                : sigo.lotPausedBg,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  void _removerFoto(ItemRespondido item, int fotoIndex) {
    final novosItens = _vistoria!.itensRespondidos.map((i) {
      if (i.itemId == item.itemId) {
        final novasFotos = List<String>.from(i.fotos)..removeAt(fotoIndex);
        return i.copyWith(fotos: novasFotos);
      }
      return i;
    }).toList();

    setState(() {
      _vistoria = _vistoria!.copyWith(itensRespondidos: novosItens);
    });
  }

  Future<void> _salvarRascunho() async {
    if (_vistoria == null) return;
    setState(() => _salvando = true);

    try {
      final now = DateTime.now();
      final itensAtualizados = _vistoria!.itensRespondidos.map((i) {
        final txt = _obsControllers[i.itemId]?.text.trim();
        return i.copyWith(observacao: txt?.isNotEmpty == true ? txt : null);
      }).toList();

      final vistoriaSalvar = _vistoria!.copyWith(
        observacoesGerais: _observacoesGeraisController.text.trim(),
        itensRespondidos: itensAtualizados,
        updatedAt: now,
      );

      await ref.read(validacaoRepositoryProvider).saveVistoria(vistoriaSalvar);

      if (mounted) {
        final sigo = context.sigoTheme;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Rascunho da vistoria salvo com sucesso!',
              style: TextStyle(color: sigo.infoInk),
            ),
            backgroundColor: sigo.isDark ? sigo.surfaceElevated : sigo.infoBg,
          ),
        );
        context.go(_validacoesListRoute);
      }
    } catch (e) {
      if (mounted) {
        final sigo = context.sigoTheme;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Erro ao salvar rascunho: $e',
              style: TextStyle(color: sigo.lotDelayedInk),
            ),
            backgroundColor: sigo.isDark
                ? sigo.surfaceElevated
                : sigo.lotDelayedBg,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Future<void> _finalizarVistoria() async {
    if (_vistoria == null) return;

    final itensAtualizados = _vistoria!.itensRespondidos.map((i) {
      final txt = _obsControllers[i.itemId]?.text.trim();
      return i.copyWith(observacao: txt?.isNotEmpty == true ? txt : null);
    }).toList();

    final vistoriaVerificar = _vistoria!.copyWith(
      observacoesGerais: _observacoesGeraisController.text.trim(),
      itensRespondidos: itensAtualizados,
    );

    // Validação estrita de critérios de conclusão
    final erros = vistoriaVerificar.validarParaConclusao();
    if (erros.isNotEmpty) {
      showDialog(
        context: context,
        builder: (ctx) {
          final dialogSigo = ctx.sigoTheme;
          return AlertDialog(
            title: Row(
              children: [
                Icon(Icons.warning, color: dialogSigo.danger),
                const SizedBox(width: 8),
                const Text('Pendências no Checklist'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: erros
                  .map(
                    (e) => Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: Text(
                        '• $e',
                        style: TextStyle(color: dialogSigo.lotDelayedInk),
                      ),
                    ),
                  )
                  .toList(),
            ),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: dialogSigo.actionBlue,
                  foregroundColor: dialogSigo.onAccent,
                ),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Entendido'),
              ),
            ],
          );
        },
      );
      return;
    }

    setState(() => _salvando = true);

    try {
      final now = DateTime.now();
      final statusFinal = vistoriaVerificar.calcularStatusFinal();

      final vistoriaFinal = vistoriaVerificar.copyWith(
        status: statusFinal,
        dataFinalizacao: now,
        updatedAt: now,
      );

      await ref.read(validacaoRepositoryProvider).saveVistoria(vistoriaFinal);

      if (mounted) {
        final sigo = context.sigoTheme;
        final isAprovado = statusFinal == ValidacaoStatus.aprovado;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isAprovado
                  ? 'Vistoria APROVADA com sucesso! Lote conforme nesta disciplina.'
                  : 'Vistoria REPROVADA. Não-conformidades registradas com evidências.',
              style: TextStyle(
                color: isAprovado ? sigo.lotOnTimeInk : sigo.lotDelayedInk,
              ),
            ),
            backgroundColor: sigo.isDark
                ? sigo.surfaceElevated
                : (isAprovado ? sigo.lotOnTimeBg : sigo.lotDelayedBg),
          ),
        );
        context.go(_validacoesListRoute);
      }
    } catch (e) {
      if (mounted) {
        final sigo = context.sigoTheme;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Erro ao finalizar vistoria: $e',
              style: TextStyle(color: sigo.lotDelayedInk),
            ),
            backgroundColor: sigo.isDark
                ? sigo.surfaceElevated
                : sigo.lotDelayedBg,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Future<void> _reabrirVistoria() async {
    if (_vistoria == null) return;
    setState(() => _salvando = true);

    try {
      await ref
          .read(validacaoRepositoryProvider)
          .reabrirVistoria(
            widget.construtoraId,
            widget.obraId,
            widget.loteId,
            _vistoria!.id,
          );

      setState(() {
        _vistoria = _vistoria!.copyWith(status: ValidacaoStatus.reaberto);
      });

      if (mounted) {
        final sigo = context.sigoTheme;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Vistoria reaberta com sucesso para re-inspeção!',
              style: TextStyle(color: sigo.lotPausedInk),
            ),
            backgroundColor: sigo.isDark
                ? sigo.surfaceElevated
                : sigo.lotPausedBg,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        final sigo = context.sigoTheme;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Erro ao reabrir vistoria: $e',
              style: TextStyle(color: sigo.lotDelayedInk),
            ),
            backgroundColor: sigo.isDark
                ? sigo.surfaceElevated
                : sigo.lotDelayedBg,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Widget _buildSelecaoTemplate(SigoThemeExtension sigo, String? loteNome) {
    final templatesAsync = ref.watch(
      templatesListStreamProvider(widget.construtoraId),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconButton(
              key: const Key('validacao_form_voltar_btn'),
              icon: const Icon(Icons.arrow_back),
              onPressed: () {
                context.go(_validacoesListRoute);
              },
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Nova Vistoria de Qualidade — ${loteNome ?? 'Lote ${widget.loteId}'}',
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
        Text(
          'Selecione o Template Corporativo de Inspeção:',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: sigo.inkPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: templatesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => Center(child: Text('Erro: $err')),
            data: (templates) {
              final ativos = templates.where((t) => t.ativo).toList();
              if (ativos.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.rule_folder,
                        size: 64,
                        color: sigo.inkDisabled,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Nenhum template de validação ativo encontrado.',
                        style: TextStyle(
                          fontSize: 16,
                          color: sigo.inkSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: sigo.actionBlue,
                          foregroundColor: sigo.onAccent,
                        ),
                        onPressed: () {
                          context.go(
                            ValidacaoPaths.templatesFor(widget.construtoraId),
                          );
                        },
                        child: const Text('Ir para Templates de Validação'),
                      ),
                    ],
                  ),
                );
              }

              return ListView.separated(
                itemCount: ativos.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final tpl = ativos[index];
                  return Card(
                    elevation: sigo.isDark ? 0 : 1,
                    color: sigo.surfaceRaised,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: sigo.borderHairline),
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: sigo.infoBg,
                        child: Text(
                          'v${tpl.version}',
                          style: TextStyle(
                            color: sigo.infoInk,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      title: Text(
                        tpl.titulo,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: sigo.inkPrimary,
                        ),
                      ),
                      subtitle: Text(
                        'Disciplina: ${tpl.disciplinaFormatada} • ${tpl.itens.length} itens de checagem',
                        style: TextStyle(
                          color: sigo.inkSecondary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      trailing: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: sigo.actionBlue,
                          foregroundColor: sigo.onAccent,
                        ),
                        onPressed: () => _iniciarComTemplate(tpl),
                        child: const Text('Utilizar Template'),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFormVistoria(SigoThemeExtension sigo, String? loteNome) {
    final v = _vistoria!;
    final df = DateFormat('dd/MM/yyyy HH:mm');
    final isFinalizada = v.isAprovado || v.isReprovado;
    final Color statusBg = v.isAprovado
        ? sigo.lotOnTimeBg
        : (v.isReprovado
              ? sigo.lotDelayedBg
              : (v.isReaberto ? sigo.lotPausedBg : sigo.infoBg));
    final Color statusFg = v.isAprovado
        ? sigo.lotOnTimeInk
        : (v.isReprovado
              ? sigo.lotDelayedInk
              : (v.isReaberto ? sigo.lotPausedInk : sigo.infoInk));
    final IconData statusIcon = v.isAprovado
        ? Icons.check_circle
        : (v.isReprovado
              ? Icons.cancel
              : (v.isReaberto ? Icons.refresh : Icons.pending));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconButton(
              key: const Key('validacao_form_voltar_btn'),
              icon: const Icon(Icons.arrow_back),
              onPressed: () {
                context.go(_validacoesListRoute);
              },
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          v.templateTitulo,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: sigo.inkPrimary,
                              ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: sigo.lotCompleteBg,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: sigo.lotCompleteInk.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Text(
                          'v${v.templateVersion}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: sigo.lotCompleteInk,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '${loteNome ?? 'Lote: ${v.loteId}'} • Inspetor: ${v.inspetorNome} • ${df.format(v.dataVistoria)}',
                    style: TextStyle(
                      fontSize: 13,
                      color: sigo.inkSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: statusBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: statusFg.withValues(alpha: 0.35)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(statusIcon, size: 14, color: statusFg),
                  const SizedBox(width: 6),
                  Text(
                    v.status.label.toUpperCase(),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: statusFg,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const Divider(height: 24),
        Expanded(
          child: ListView(
            children: [
              Text(
                'Itens de Avaliação do Checklist (${v.itensRespondidos.length})',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: sigo.inkPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 12),
              ...v.itensRespondidos.map((item) {
                final obsCtrl =
                    _obsControllers[item.itemId] ??
                    TextEditingController(text: item.observacao ?? '');

                return Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  elevation: sigo.isDark ? 0 : 1,
                  color: sigo.surfaceRaised,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: item.isNaoConforme
                          ? sigo.danger.withValues(alpha: 0.5)
                          : sigo.borderHairline,
                      width: item.isNaoConforme ? 1.5 : 1,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                item.titulo,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: sigo.inkPrimary,
                                ),
                              ),
                            ),
                            if (item.obrigatorio)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: sigo.surfaceElevated,
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(
                                    color: sigo.borderHairline,
                                  ),
                                ),
                                child: Text(
                                  'Obrigatório',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: sigo.inkSecondary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // Segmented control / radio buttons
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ChoiceChip(
                              label: Text(
                                'Conforme',
                                style: TextStyle(
                                  color: item.isConforme
                                      ? sigo.lotOnTimeInk
                                      : sigo.inkSecondary,
                                  fontWeight: item.isConforme
                                      ? FontWeight.w600
                                      : FontWeight.normal,
                                ),
                              ),
                              selected: item.isConforme,
                              selectedColor: sigo.lotOnTimeBg,
                              checkmarkColor: sigo.lotOnTimeInk,
                              side: BorderSide(
                                color: item.isConforme
                                    ? sigo.lotOnTimeInk.withValues(alpha: 0.4)
                                    : sigo.borderHairline,
                              ),
                              onSelected: isFinalizada
                                  ? null
                                  : (sel) {
                                      if (sel) {
                                        _alterarStatusItem(
                                          item.itemId,
                                          ItemConformidadeStatus.conforme,
                                        );
                                      }
                                    },
                            ),
                            ChoiceChip(
                              label: Text(
                                'Não Conforme',
                                style: TextStyle(
                                  color: item.isNaoConforme
                                      ? sigo.lotDelayedInk
                                      : sigo.inkSecondary,
                                  fontWeight: item.isNaoConforme
                                      ? FontWeight.w600
                                      : FontWeight.normal,
                                ),
                              ),
                              selected: item.isNaoConforme,
                              selectedColor: sigo.lotDelayedBg,
                              checkmarkColor: sigo.lotDelayedInk,
                              side: BorderSide(
                                color: item.isNaoConforme
                                    ? sigo.lotDelayedInk.withValues(alpha: 0.4)
                                    : sigo.borderHairline,
                              ),
                              onSelected: isFinalizada
                                  ? null
                                  : (sel) {
                                      if (sel) {
                                        _alterarStatusItem(
                                          item.itemId,
                                          ItemConformidadeStatus.nao_conforme,
                                        );
                                      }
                                    },
                            ),
                            ChoiceChip(
                              label: Text(
                                'N/A',
                                style: TextStyle(
                                  color: item.isNaoSeAplica
                                      ? sigo.inkPrimary
                                      : sigo.inkSecondary,
                                  fontWeight: item.isNaoSeAplica
                                      ? FontWeight.w600
                                      : FontWeight.normal,
                                ),
                              ),
                              selected: item.isNaoSeAplica,
                              selectedColor: sigo.surfaceElevated,
                              checkmarkColor: sigo.inkPrimary,
                              side: BorderSide(
                                color: item.isNaoSeAplica
                                    ? sigo.borderControl
                                    : sigo.borderHairline,
                              ),
                              onSelected: isFinalizada
                                  ? null
                                  : (sel) {
                                      if (sel) {
                                        _alterarStatusItem(
                                          item.itemId,
                                          ItemConformidadeStatus.nao_se_aplica,
                                        );
                                      }
                                    },
                            ),
                          ],
                        ),
                        if (item.isNaoConforme) ...[
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: sigo.lotDelayedBg,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: sigo.lotDelayedInk.withValues(
                                  alpha: 0.35,
                                ),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.warning,
                                      size: 18,
                                      color: sigo.lotDelayedInk,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        'Exigência de Justificativa e Evidência Fotográfica',
                                        style: TextStyle(
                                          color: sigo.lotDelayedInk,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: obsCtrl,
                                  readOnly: isFinalizada,
                                  decoration: InputDecoration(
                                    labelText:
                                        'Descrição da Não-Conformidade *',
                                    hintText:
                                        'Descreva a irregularidade e o retrabalho necessário...',
                                    border: const OutlineInputBorder(),
                                    filled: true,
                                    fillColor: sigo.isDark
                                        ? sigo.surfaceElevated
                                        : sigo.surfaceRaised,
                                  ),
                                  maxLines: 2,
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Fotos de Evidência (${item.fotos.length}) *',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                        color: sigo.inkPrimary,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                    if (!isFinalizada)
                                      ElevatedButton.icon(
                                        onPressed: _salvando
                                            ? null
                                            : () => _adicionarFoto(item),
                                        icon: const Icon(
                                          Icons.camera_alt,
                                          size: 16,
                                        ),
                                        label: const Text('Anexar Foto'),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: sigo.danger,
                                          foregroundColor: sigo.onAccent,
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                if (item.fotos.isEmpty)
                                  Text(
                                    'Pelo menos 1 foto é obrigatória para concluir vistoria reprovada.',
                                    style: TextStyle(
                                      color: sigo.lotDelayedInk,
                                      fontSize: 12,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  )
                                else
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: List.generate(item.fotos.length, (
                                      fIdx,
                                    ) {
                                      final fUrl = item.fotos[fIdx];
                                      return Stack(
                                        children: [
                                          Container(
                                            width: 90,
                                            height: 90,
                                            decoration: BoxDecoration(
                                              color: sigo.surfaceElevated,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              border: Border.all(
                                                color: sigo.borderControl,
                                              ),
                                            ),
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              child: fUrl.startsWith('http')
                                                  ? Image.network(
                                                      fUrl,
                                                      fit: BoxFit.cover,
                                                      errorBuilder:
                                                          (
                                                            context,
                                                            error,
                                                            stackTrace,
                                                          ) => const Icon(
                                                            Icons.broken_image,
                                                          ),
                                                    )
                                                  : Icon(
                                                      Icons.photo_camera,
                                                      size: 36,
                                                      color: sigo.inkDisabled,
                                                    ),
                                            ),
                                          ),
                                          if (!isFinalizada)
                                            Positioned(
                                              top: 2,
                                              right: 2,
                                              child: InkWell(
                                                onTap: () =>
                                                    _removerFoto(item, fIdx),
                                                child: Container(
                                                  decoration: BoxDecoration(
                                                    color: sigo.surfaceBase
                                                        .withValues(
                                                          alpha: 0.85,
                                                        ),
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: Icon(
                                                    Icons.close,
                                                    color: sigo.inkPrimary,
                                                    size: 18,
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      );
                                    }),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 16),
              Text(
                'Observações Gerais da Vistoria',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: sigo.inkPrimary,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _observacoesGeraisController,
                readOnly: isFinalizada,
                decoration: const InputDecoration(
                  hintText:
                      'Insira comentários finais ou diretrizes para a equipe do loteamento...',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
        const Divider(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (v.isReprovado)
              ElevatedButton.icon(
                onPressed: _salvando ? null : _reabrirVistoria,
                icon: const Icon(Icons.refresh),
                label: const Text('Reabrir para Re-inspeção'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: sigo.lotPausedInk,
                  foregroundColor: sigo.onAccent,
                ),
              ),
            if (!isFinalizada) ...[
              OutlinedButton(
                onPressed: _salvando ? null : _salvarRascunho,
                child: const Text('Salvar Rascunho'),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: _salvando ? null : _finalizarVistoria,
                icon: _salvando
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: sigo.onAccent,
                        ),
                      )
                    : const Icon(Icons.check_circle),
                label: const Text('Concluir e Finalizar Vistoria'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: sigo.actionBlue,
                  foregroundColor: sigo.onAccent,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final sigo = context.sigoTheme;
    final hasGoRouter = SigoBreadcrumbs.maybeStateOf(context) != null;
    final lote = ref.watch(watchLoteProvider(widget.loteId)).value;
    final loteNome = (lote != null && lote.name.trim().isNotEmpty)
        ? lote.name.trim()
        : null;

    return SigoLayout(
      title: 'Vistoria de Validação',
      activeRoute: _validacoesListRoute,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasGoRouter) const SigoBreadcrumbs(),
          Expanded(
            child: _carregando
                ? const Center(child: CircularProgressIndicator())
                : _erroCarregamento != null
                ? Center(child: Text(_erroCarregamento!))
                : _vistoria == null
                ? _buildSelecaoTemplate(sigo, loteNome)
                : _buildFormVistoria(sigo, loteNome),
          ),
        ],
      ),
    );
  }
}
