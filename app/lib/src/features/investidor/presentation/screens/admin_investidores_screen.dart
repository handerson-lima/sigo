import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../common_widgets/sigo_layout.dart';
import '../../../../design_system/sigo_theme.dart';
import '../../application/investidor_providers.dart';
import '../../domain/investidor_models.dart';
import '../utils/invite_link_builder.dart';
import '../widgets/auditoria_doc_drawer.dart';
import '../widgets/cadastrar_investidor_dialog.dart';
import '../widgets/novo_aporte_dialog.dart';
import '../widgets/publicar_marco_dialog.dart';
import '../widgets/renovar_aporte_dialog.dart';

/// Painel administrativo do Portal do Investidor (KPIs, carteira, aportes e docs).
class AdminInvestidoresScreen extends ConsumerStatefulWidget {
  final String construtoraId;
  final void Function(InvestidorProfile? investidor)? onNovoAporte;
  final void Function(DocumentoInvestidor? doc)? onAuditarDocs;
  final VoidCallback? onPublicarMarco;
  final void Function(Aporte aporte)? onRenovarAporte;
  final VoidCallback? onCadastrarInvestidor;
  final VoidCallback? onCopiarLinkConvite;
  final Uri? inviteBaseUri;

  const AdminInvestidoresScreen({
    super.key,
    required this.construtoraId,
    this.onNovoAporte,
    this.onAuditarDocs,
    this.onPublicarMarco,
    this.onRenovarAporte,
    this.onCadastrarInvestidor,
    this.onCopiarLinkConvite,
    this.inviteBaseUri,
  });

  @override
  ConsumerState<AdminInvestidoresScreen> createState() =>
      _AdminInvestidoresScreenState();
}

class _AdminInvestidoresScreenState
    extends ConsumerState<AdminInvestidoresScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: r'R$',
  );
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');

  String _searchQuery = '';
  StatusAprovacao? _statusFilter;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _selectTab(int index) {
    if (_tabController.index != index) {
      _tabController.animateTo(index);
    }
    setState(() {});
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _atualizarStatusInvestidor(
    InvestidorProfile investidor,
    StatusAprovacao novoStatus,
  ) async {
    final ok = await ref
        .read(investidorActionControllerProvider.notifier)
        .atualizarStatusAprovacao(uid: investidor.uid, status: novoStatus);

    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (ok) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Investidor ${investidor.nome} atualizado para ${novoStatus.label}.',
          ),
        ),
      );
    } else {
      final error = ref.read(investidorActionControllerProvider).error;
      final sigo = context.sigoTheme;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Erro ao atualizar investidor: $error',
            style: TextStyle(color: sigo.onAccent),
          ),
          backgroundColor: sigo.danger,
        ),
      );
    }
  }

  void _abrirNovoAporte(InvestidorProfile? investidor) {
    if (widget.onNovoAporte != null) {
      widget.onNovoAporte!(investidor);
      return;
    }
    NovoAporteDialog.show(
      context,
      construtoraId: widget.construtoraId.trim(),
      investidorInicial: investidor,
    );
  }

  void _abrirAuditoriaDocs(DocumentoInvestidor? doc) {
    if (widget.onAuditarDocs != null) {
      widget.onAuditarDocs!(doc);
      return;
    }
    AuditoriaDocDrawer.show(
      context,
      construtoraId: widget.construtoraId.trim(),
      documentoInicial: doc,
    );
  }

  void _abrirPublicarMarco() {
    if (widget.onPublicarMarco != null) {
      widget.onPublicarMarco!();
      return;
    }
    PublicarMarcoDialog.show(
      context,
      construtoraId: widget.construtoraId.trim(),
    );
  }

  void _abrirRenovarAporte(Aporte aporte) {
    if (widget.onRenovarAporte != null) {
      widget.onRenovarAporte!(aporte);
      return;
    }
    RenovarAporteDialog.show(
      context,
      aporte: aporte,
    );
  }

  Future<void> _copiarLinkConvite() async {
    if (widget.onCopiarLinkConvite != null) {
      widget.onCopiarLinkConvite!();
      return;
    }
    final link = buildInvestidorInviteLink(
      widget.construtoraId,
      baseUri: widget.inviteBaseUri,
    );
    await Clipboard.setData(ClipboardData(text: link));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Link de convite copiado! Envie para o investidor se cadastrar.',
        ),
      ),
    );
  }

  void _abrirCadastrarInvestidor() {
    if (widget.onCadastrarInvestidor != null) {
      widget.onCadastrarInvestidor!();
      return;
    }
    CadastrarInvestidorDialog.show(
      context,
      construtoraId: widget.construtoraId.trim(),
      inviteBaseUri: widget.inviteBaseUri,
    );
  }

  Future<void> _confirmarLiquidacao(Aporte aporte) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Liquidar aporte'),
        content: Text(
          'Confirmar liquidação do aporte de ${aporte.investidorNome} '
          'no lote ${aporte.loteIdentificacao} '
          '(${_currencyFormat.format(aporte.valorTotalReceber)})?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Confirmar liquidação'),
          ),
        ],
      ),
    );

    if (confirmado != true || !mounted) return;

    final ok = await ref
        .read(investidorActionControllerProvider.notifier)
        .liquidarAporte(aporte.id);

    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (ok) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Aporte liquidado com sucesso.')),
      );
    } else {
      final error = ref.read(investidorActionControllerProvider).error;
      final sigo = context.sigoTheme;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Erro ao liquidar aporte: $error',
            style: TextStyle(color: sigo.onAccent),
          ),
          backgroundColor: sigo.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final sigo = context.sigoTheme;
    final cId = widget.construtoraId.trim();
    if (cId.isEmpty) {
      return SigoLayout(
        title: 'Portal do Investidor',
        activeRoute: '/',
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.business_outlined,
                      size: 48,
                      color: sigo.actionBlue,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Nenhuma construtora selecionada',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Selecione uma construtora para gerenciar investidores, aportes e documentos.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final kpis = ref.watch(adminInvestidorKpisProvider(cId));
    final investidoresAsync = ref.watch(adminInvestidoresProvider(cId));
    final aportesAsync = ref.watch(adminAportesProvider(cId));
    final docsEmAnaliseAsync = ref.watch(adminDocumentosEmAnaliseProvider(cId));
    final actionState = ref.watch(investidorActionControllerProvider);
    final isActionLoading = actionState.isLoading;

    final investidoresMap = <String, InvestidorProfile>{
      for (final inv in investidoresAsync.value ?? const <InvestidorProfile>[])
        inv.uid: inv,
    };

    return SigoLayout(
      title: 'Portal do Investidor',
      activeRoute: '/construtoras/$cId/investidores',
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton.icon(
                  key: const Key('btn-copiar-link-convite'),
                  onPressed: _copiarLinkConvite,
                  icon: const Icon(Icons.link),
                  label: const Text('Link de Convite'),
                ),
                OutlinedButton.icon(
                  key: const Key('btn-cadastrar-investidor'),
                  onPressed: _abrirCadastrarInvestidor,
                  icon: const Icon(Icons.person_add_alt_1),
                  label: const Text('Cadastrar Investidor'),
                ),
                OutlinedButton.icon(
                  key: const ValueKey('admin-publicar-marco-button'),
                  onPressed: _abrirPublicarMarco,
                  icon: const Icon(Icons.flag_outlined, size: 18),
                  label: const Text('Publicar Marco'),
                ),
                FilledButton.icon(
                  key: const ValueKey('admin-novo-aporte-button'),
                  onPressed: () => _abrirNovoAporte(null),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Novo Aporte'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _KpiSection(
              kpis: kpis,
              currencyFormat: _currencyFormat,
              onDocsTap: () {
                _selectTab(2);
                _abrirAuditoriaDocs(null);
              },
              onVencendoTap: () => _selectTab(1),
            ),
            const SizedBox(height: 24),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TabBar(
                    controller: _tabController,
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    onTap: _selectTab,
                    tabs: [
                      const Tab(text: 'Carteira de Investidores'),
                      const Tab(text: 'Aportes'),
                      Tab(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('Documentos em Análise'),
                            if (kpis.docsEmAnaliseCount > 0) ...[
                              const SizedBox(width: 8),
                              _CountBadge(
                                count: kpis.docsEmAnaliseCount,
                                color: sigo.lotPausedInk,
                                textColor: sigo.onAccent,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: IndexedStack(
                      index: _tabController.index,
                      children: [
                        Visibility(
                          visible: _tabController.index == 0,
                          maintainState: true,
                          child: _CarteiraTab(
                            investidoresAsync: investidoresAsync,
                            searchController: _searchController,
                            searchQuery: _searchQuery,
                            statusFilter: _statusFilter,
                            isActionLoading: isActionLoading,
                            onSearchChanged: (value) {
                              setState(() {
                                _searchQuery = value;
                              });
                            },
                            onStatusFilterChanged: (status) {
                              setState(() {
                                _statusFilter = status;
                              });
                            },
                            onAprovar: (inv) => _atualizarStatusInvestidor(
                              inv,
                              StatusAprovacao.aprovado,
                            ),
                            onBloquear: (inv) => _atualizarStatusInvestidor(
                              inv,
                              StatusAprovacao.bloqueado,
                            ),
                            onNovoAporte: _abrirNovoAporte,
                          ),
                        ),
                        Visibility(
                          visible: _tabController.index == 1,
                          maintainState: true,
                          child: _AportesTab(
                            aportesAsync: aportesAsync,
                            currencyFormat: _currencyFormat,
                            dateFormat: _dateFormat,
                            isActionLoading: isActionLoading,
                            onRenovarAporte: _abrirRenovarAporte,
                            onLiquidarAporte: _confirmarLiquidacao,
                          ),
                        ),
                        Visibility(
                          visible: _tabController.index == 2,
                          maintainState: true,
                          child: _DocumentosEmAnaliseTab(
                            docsAsync: docsEmAnaliseAsync,
                            investidoresMap: investidoresMap,
                            dateFormat: _dateFormat,
                            onAuditarDocs: _abrirAuditoriaDocs,
                          ),
                        ),
                      ],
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
}

class _KpiSection extends StatelessWidget {
  final AdminInvestidorKpis kpis;
  final NumberFormat currencyFormat;
  final VoidCallback onDocsTap;
  final VoidCallback onVencendoTap;

  const _KpiSection({
    required this.kpis,
    required this.currencyFormat,
    required this.onDocsTap,
    required this.onVencendoTap,
  });

  @override
  Widget build(BuildContext context) {
    final sigo = context.sigoTheme;
    final hasDocsAlert = kpis.docsEmAnaliseCount > 0;
    final hasVencendoAlert = kpis.aportesVencendo30dCount > 0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 1100
            ? 5
            : width >= 720
                ? 3
                : width >= 460
                    ? 2
                    : 1;
        const spacing = 12.0;
        final cardWidth = (width - (spacing * (columns - 1))) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            SizedBox(
              width: cardWidth,
              child: _KpiCard(
                key: const ValueKey('kpi-total-captado'),
                title: 'Total Captado',
                value: currencyFormat.format(kpis.totalCaptado),
                icon: Icons.savings_outlined,
                iconColor: sigo.actionBlue,
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: _KpiCard(
                key: const ValueKey('kpi-total-a-pagar'),
                title: 'Total a Pagar',
                value: currencyFormat.format(kpis.totalAPagar),
                icon: Icons.account_balance_wallet_outlined,
                iconColor: sigo.lotOnTimeInk,
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: _KpiCard(
                key: const ValueKey('kpi-investidores-ativos'),
                title: 'Investidores Ativos',
                value: '${kpis.investidoresAtivosCount}',
                subtitle: '${kpis.investidoresPendentesCount} pendente(s)',
                icon: Icons.groups_outlined,
                iconColor: sigo.lotCompleteInk,
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: _KpiCard(
                key: const ValueKey('kpi-docs-em-analise'),
                title: 'Docs em Análise',
                value: '${kpis.docsEmAnaliseCount}',
                subtitle: hasDocsAlert
                    ? 'Clique para auditar'
                    : 'Sem pendências',
                icon: Icons.description_outlined,
                iconColor: hasDocsAlert
                    ? sigo.lotPausedInk
                    : sigo.inkDisabled,
                badgeText: hasDocsAlert ? '${kpis.docsEmAnaliseCount}' : null,
                badgeColor: sigo.lotPausedInk,
                highlightColor: hasDocsAlert ? sigo.lotPausedInk : null,
                onTap: onDocsTap,
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: _KpiCard(
                key: const ValueKey('kpi-aportes-vencendo-30d'),
                title: 'Aportes <= 30d',
                value: '${kpis.aportesVencendo30dCount}',
                subtitle: hasVencendoAlert
                    ? 'Atenção ao vencimento'
                    : 'Nenhum vencendo',
                icon: Icons.schedule_outlined,
                iconColor: hasVencendoAlert
                    ? sigo.danger
                    : sigo.inkDisabled,
                badgeText: hasVencendoAlert ? 'Alerta' : null,
                badgeColor: sigo.lotPausedInk,
                highlightColor: hasVencendoAlert ? sigo.danger : null,
                onTap: onVencendoTap,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String title;
  final String value;
  final String? subtitle;
  final IconData icon;
  final Color iconColor;
  final String? badgeText;
  final Color? badgeColor;
  final Color? highlightColor;
  final VoidCallback? onTap;

  const _KpiCard({
    super.key,
    required this.title,
    required this.value,
    this.subtitle,
    required this.icon,
    required this.iconColor,
    this.badgeText,
    this.badgeColor,
    this.highlightColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final sigo = context.sigoTheme;
    final borderSide = highlightColor != null
        ? BorderSide(color: highlightColor!.withValues(alpha: 0.65), width: 1.5)
        : BorderSide(color: sigo.borderHairline);

    final content = Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: iconColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: sigo.inkSecondary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (badgeText != null && badgeColor != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badgeText!,
                    style: TextStyle(
                      color: sigo.onAccent,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: highlightColor ?? sigo.inkPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            overflow: TextOverflow.ellipsis,
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: highlightColor ?? sigo.inkSecondary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );

    return Card(
      elevation: 0,
      color: highlightColor != null
          ? highlightColor!.withValues(alpha: sigo.isDark ? 0.14 : 0.08)
          : sigo.surfaceRaised,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: borderSide,
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap != null ? InkWell(onTap: onTap, child: content) : content,
    );
  }
}

class _CarteiraTab extends StatelessWidget {
  final AsyncValue<List<InvestidorProfile>> investidoresAsync;
  final TextEditingController searchController;
  final String searchQuery;
  final StatusAprovacao? statusFilter;
  final bool isActionLoading;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<StatusAprovacao?> onStatusFilterChanged;
  final void Function(InvestidorProfile investidor) onAprovar;
  final void Function(InvestidorProfile investidor) onBloquear;
  final void Function(InvestidorProfile? investidor)? onNovoAporte;

  const _CarteiraTab({
    required this.investidoresAsync,
    required this.searchController,
    required this.searchQuery,
    required this.statusFilter,
    required this.isActionLoading,
    required this.onSearchChanged,
    required this.onStatusFilterChanged,
    required this.onAprovar,
    required this.onBloquear,
    required this.onNovoAporte,
  });

  List<InvestidorProfile> _filtrar(List<InvestidorProfile> investidores) {
    final normalizedQuery = searchQuery.trim().toLowerCase();
    final digitsQuery = normalizedQuery.replaceAll(RegExp(r'\D'), '');

    return investidores.where((inv) {
      if (statusFilter != null && inv.statusAprovacao != statusFilter) {
        return false;
      }
      if (normalizedQuery.isEmpty) return true;

      final matchNome = inv.nome.toLowerCase().contains(normalizedQuery);
      final matchEmail = inv.email.toLowerCase().contains(normalizedQuery);
      final matchCpfTexto = inv.cpf.toLowerCase().contains(normalizedQuery);
      final cpfDigits = inv.cpf.replaceAll(RegExp(r'\D'), '');
      final matchCpfDigits =
          digitsQuery.isNotEmpty && cpfDigits.contains(digitsQuery);

      return matchNome || matchEmail || matchCpfTexto || matchCpfDigits;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 260, maxWidth: 380),
              child: TextField(
                key: const ValueKey('investidores-search-field'),
                controller: searchController,
                onChanged: onSearchChanged,
                decoration: InputDecoration(
                  hintText: 'Buscar por nome, CPF ou e-mail',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: searchQuery.isNotEmpty
                      ? IconButton(
                          tooltip: 'Limpar busca',
                          onPressed: () {
                            searchController.clear();
                            onSearchChanged('');
                          },
                          icon: const Icon(Icons.clear),
                        )
                      : null,
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Todos'),
                  selected: statusFilter == null,
                  onSelected: (_) => onStatusFilterChanged(null),
                ),
                for (final status in StatusAprovacao.values)
                  ChoiceChip(
                    key: ValueKey('filter-status-${status.wireValue}'),
                    label: Text(status.label),
                    selected: statusFilter == status,
                    onSelected: (_) => onStatusFilterChanged(
                      statusFilter == status ? null : status,
                    ),
                  ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        investidoresAsync.when(
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: CircularProgressIndicator(),
            ),
          ),
          error: (err, _) => Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Erro ao carregar investidores: $err'),
          ),
          data: (investidores) {
            final filtrados = _filtrar(investidores);
            if (filtrados.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  child: Text('Nenhum investidor encontrado para os filtros.'),
                ),
              );
            }

            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filtrados.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final inv = filtrados[index];
                return _InvestidorRowCard(
                  investidor: inv,
                  isActionLoading: isActionLoading,
                  onAprovar: () => onAprovar(inv),
                  onBloquear: () => onBloquear(inv),
                  onNovoAporte: onNovoAporte != null
                      ? () => onNovoAporte!(inv)
                      : null,
                );
              },
            );
          },
        ),
      ],
    );
  }
}

class _InvestidorRowCard extends StatelessWidget {
  final InvestidorProfile investidor;
  final bool isActionLoading;
  final VoidCallback onAprovar;
  final VoidCallback onBloquear;
  final VoidCallback? onNovoAporte;

  const _InvestidorRowCard({
    required this.investidor,
    required this.isActionLoading,
    required this.onAprovar,
    required this.onBloquear,
    required this.onNovoAporte,
  });

  @override
  Widget build(BuildContext context) {
    final sigo = context.sigoTheme;
    final statusStyle = _statusAprovacaoStyle(investidor.statusAprovacao, sigo);
    final lotesCount = investidor.lotesVinculados.length;

    return Card(
      key: ValueKey('investidor-card-${investidor.uid}'),
      elevation: 0,
      color: sigo.surfaceRaised,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: sigo.borderHairline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Wrap(
          spacing: 16,
          runSpacing: 12,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 220, maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          investidor.nome.isNotEmpty
                              ? investidor.nome
                              : 'Sem nome',
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _StatusChip(
                        label: investidor.statusAprovacao.label,
                        bg: statusStyle.bg,
                        ink: statusStyle.ink,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${investidor.email} • CPF: ${investidor.cpf}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: sigo.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$lotesCount ${lotesCount == 1 ? 'lote vinculado' : 'lotes vinculados'}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (investidor.statusAprovacao != StatusAprovacao.aprovado)
                  FilledButton.tonalIcon(
                    key: ValueKey('aprovar-${investidor.uid}'),
                    onPressed: isActionLoading ? null : onAprovar,
                    icon: const Icon(Icons.check_circle_outline, size: 18),
                    label: Text(
                      investidor.statusAprovacao == StatusAprovacao.bloqueado
                          ? 'Reativar'
                          : 'Aprovar',
                    ),
                  ),
                if (investidor.statusAprovacao != StatusAprovacao.bloqueado)
                  OutlinedButton.icon(
                    key: ValueKey('bloquear-${investidor.uid}'),
                    onPressed: isActionLoading ? null : onBloquear,
                    icon: const Icon(Icons.block, size: 18),
                    label: const Text('Bloquear'),
                  ),
                FilledButton.icon(
                  key: ValueKey('novo-aporte-${investidor.uid}'),
                  onPressed: isActionLoading ? null : onNovoAporte,
                  icon: const Icon(Icons.add_card_outlined, size: 18),
                  label: Text(
                    investidor.statusAprovacao == StatusAprovacao.bloqueado
                        ? 'Reativar e Aportar'
                        : 'Novo Aporte',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AportesTab extends StatelessWidget {
  final AsyncValue<List<Aporte>> aportesAsync;
  final NumberFormat currencyFormat;
  final DateFormat dateFormat;
  final bool isActionLoading;
  final void Function(Aporte aporte)? onRenovarAporte;
  final Future<void> Function(Aporte aporte) onLiquidarAporte;

  const _AportesTab({
    required this.aportesAsync,
    required this.currencyFormat,
    required this.dateFormat,
    required this.isActionLoading,
    required this.onRenovarAporte,
    required this.onLiquidarAporte,
  });

  @override
  Widget build(BuildContext context) {
    return aportesAsync.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (err, _) => Padding(
        padding: const EdgeInsets.all(24),
        child: Text('Erro ao carregar aportes: $err'),
      ),
      data: (aportes) {
        if (aportes.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('Nenhum aporte cadastrado.')),
          );
        }

        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: aportes.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final sigo = context.sigoTheme;
            final aporte = aportes[index];
            final aporteStyle = _statusAporteStyle(aporte.status, sigo);
            final vencendo = aporte.isVencendoEm30Dias();
            final dias = aporte.diasRestantes();
            final canManage =
                aporte.status == StatusAporte.ativo ||
                aporte.status == StatusAporte.vencendo;

            return Card(
              key: ValueKey('aporte-card-${aporte.id}'),
              elevation: 0,
              color: vencendo
                  ? sigo.lotPausedBg
                  : sigo.surfaceRaised,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(
                  color: vencendo
                      ? sigo.lotPausedInk
                      : sigo.borderHairline,
                  width: vencendo ? 1.5 : 1,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  aporte.investidorNome,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleSmall
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  '• Lote ${aporte.loteIdentificacao}',
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ),
                            ],
                          ),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              _StatusChip(
                                label: aporte.status.label,
                                bg: aporteStyle.bg,
                                ink: aporteStyle.ink,
                              ),
                              if (vencendo)
                                _StatusChip(
                                  key: ValueKey('aporte-alerta-${aporte.id}'),
                                  label: dias < 0
                                      ? 'Vencido há ${-dias}d'
                                      : 'Vence em ${dias}d (<= 30d)',
                                  bg: sigo.lotPausedBg,
                                  ink: sigo.lotPausedInk,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 24,
                      runSpacing: 8,
                      children: [
                        _MetricText(
                          label: 'Valor Aportado',
                          value: currencyFormat.format(aporte.valorAportado),
                        ),
                        _MetricText(
                          label: 'Taxa',
                          value:
                              '${aporte.taxaRetornoPercentual.toStringAsFixed(2).replaceAll('.', ',')}%',
                        ),
                        _MetricText(
                          label: 'Lucro Estimado',
                          value: currencyFormat.format(aporte.lucroEstimado),
                        ),
                        _MetricText(
                          label: 'Total a Receber',
                          value: currencyFormat.format(aporte.valorTotalReceber),
                        ),
                        _MetricText(
                          label: 'Vencimento',
                          value: dateFormat.format(aporte.dataVencimento),
                          highlight: vencendo ? sigo.lotPausedInk : null,
                        ),
                      ],
                    ),
                    if (canManage) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            key: ValueKey('renovar-aporte-${aporte.id}'),
                            onPressed: isActionLoading || onRenovarAporte == null
                                ? null
                                : () => onRenovarAporte!(aporte),
                            icon: const Icon(Icons.autorenew, size: 18),
                            label: const Text('Renovar'),
                          ),
                          FilledButton.tonalIcon(
                            key: ValueKey('liquidar-aporte-${aporte.id}'),
                            onPressed: isActionLoading
                                ? null
                                : () => onLiquidarAporte(aporte),
                            icon: const Icon(Icons.payments_outlined, size: 18),
                            label: const Text('Liquidar'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _DocumentosEmAnaliseTab extends StatelessWidget {
  final AsyncValue<List<DocumentoInvestidor>> docsAsync;
  final Map<String, InvestidorProfile> investidoresMap;
  final DateFormat dateFormat;
  final void Function(DocumentoInvestidor? doc)? onAuditarDocs;

  const _DocumentosEmAnaliseTab({
    required this.docsAsync,
    required this.investidoresMap,
    required this.dateFormat,
    required this.onAuditarDocs,
  });

  @override
  Widget build(BuildContext context) {
    return docsAsync.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (err, _) => Padding(
        padding: const EdgeInsets.all(24),
        child: Text('Erro ao carregar documentos: $err'),
      ),
      data: (docs) {
        if (docs.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(
              child: Text('Nenhum documento em análise no momento.'),
            ),
          );
        }

        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: docs.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final sigo = context.sigoTheme;
            final doc = docs[index];
            final investidorNome =
                investidoresMap[doc.investidorId]?.nome ?? doc.investidorId;

            return Card(
              key: ValueKey('doc-analise-card-${doc.id}'),
              elevation: 0,
              color: sigo.surfaceRaised,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(color: sigo.borderHairline),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Wrap(
                  spacing: 16,
                  runSpacing: 12,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 220,
                        maxWidth: 460,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                doc.nomeArquivo,
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              _StatusChip(
                                label: 'Em análise',
                                bg: sigo.lotPausedBg,
                                ink: sigo.lotPausedInk,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${doc.tipo.label} • Investidor: $investidorNome • '
                            'Enviado em ${dateFormat.format(doc.uploadedAt)}',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: sigo.inkSecondary,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                        ],
                      ),
                    ),
                    FilledButton.icon(
                      key: ValueKey('auditar-doc-${doc.id}'),
                      onPressed: onAuditarDocs != null
                          ? () => onAuditarDocs!(doc)
                          : null,
                      icon: const Icon(Icons.fact_check_outlined, size: 18),
                      label: const Text('Auditar'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _MetricText extends StatelessWidget {
  final String label;
  final String value;
  final Color? highlight;

  const _MetricText({
    required this.label,
    required this.value,
    this.highlight,
  });

  @override
  Widget build(BuildContext context) {
    final sigo = context.sigoTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: sigo.inkSecondary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: highlight ?? sigo.inkPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final Color bg;
  final Color ink;

  const _StatusChip({
    super.key,
    required this.label,
    required this.bg,
    required this.ink,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: ink.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: ink,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _CountBadge extends StatelessWidget {
  final int count;
  final Color color;
  final Color textColor;

  const _CountBadge({
    required this.count,
    required this.color,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$count',
        style: TextStyle(
          color: textColor,
          fontSize: 11,
          fontWeight: FontWeight.bold,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

({Color bg, Color ink}) _statusAprovacaoStyle(
  StatusAprovacao status,
  SigoThemeExtension sigo,
) {
  return switch (status) {
    StatusAprovacao.pendente => (bg: sigo.lotPausedBg, ink: sigo.lotPausedInk),
    StatusAprovacao.aprovado => (bg: sigo.lotOnTimeBg, ink: sigo.lotOnTimeInk),
    StatusAprovacao.bloqueado => (bg: sigo.lotDelayedBg, ink: sigo.lotDelayedInk),
  };
}

({Color bg, Color ink}) _statusAporteStyle(
  StatusAporte status,
  SigoThemeExtension sigo,
) {
  return switch (status) {
    StatusAporte.ativo => (bg: sigo.lotOnTimeBg, ink: sigo.lotOnTimeInk),
    StatusAporte.vencendo => (bg: sigo.lotPausedBg, ink: sigo.lotPausedInk),
    StatusAporte.liquidado => (bg: sigo.surfaceElevated, ink: sigo.inkSecondary),
    StatusAporte.renovado => (bg: sigo.lotCompleteBg, ink: sigo.lotCompleteInk),
  };
}
