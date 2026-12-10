import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../common_widgets/sigo_layout.dart';
import '../../../core/contracts.dart';
import '../../../core/sigo_modules.dart';
import '../../../design_system/sigo_theme.dart';
import '../../construtoras/domain/membro.dart';
import '../../construtoras/presentation/membros_providers.dart';
import '../../construtoras/presentation/widgets/atribuir_obra_dialog.dart';
import '../../construtoras/presentation/widgets/role_chip.dart';
import '../../obras/domain/obra.dart';
import '../../obras/domain/obra_member.dart';
import 'permissoes_controller.dart';

enum _PermissoesViewMode { porMembro, matriz }

enum _FiltroListaMembros { todos, personalizados, admins }

/// Central de Permissões de Módulos do SIGO.
class PermissoesScreen extends ConsumerStatefulWidget {
  final String construtoraId;
  final String? initialUserId;

  const PermissoesScreen({
    super.key,
    required this.construtoraId,
    this.initialUserId,
  });

  @override
  ConsumerState<PermissoesScreen> createState() => _PermissoesScreenState();
}

class _PermissoesScreenState extends ConsumerState<PermissoesScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  _PermissoesViewMode _viewMode = _PermissoesViewMode.porMembro;
  _FiltroListaMembros _filtro = _FiltroListaMembros.todos;

  String? _selectedUid;
  bool _mobileShowingDetail = false;
  final Map<String, MemberPermissionsDraft> _drafts = {};
  bool _isSaving = false;
  String? _saveError;

  @override
  void initState() {
    super.initState();
    if (widget.initialUserId != null && widget.initialUserId!.isNotEmpty) {
      _selectedUid = widget.initialUserId;
      _mobileShowingDetail = true;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  MemberPermissionsDraft _buildDraftFor(
    Membro membro,
    List<({Obra obra, ObraMember vinculo})> obrasVinculadas,
  ) {
    final baseOrg = membro.modules.map(normalizeModule).toSet();
    final baseObras = <String, ObraPermissionDraft>{
      for (final entry in obrasVinculadas)
        entry.obra.id: ObraPermissionDraft(
          role: entry.vinculo.isAdmin ? 'admin' : 'operario',
          modules: entry.vinculo.modules.map(normalizeModule).toSet(),
          isActive: entry.vinculo.isActive,
        ),
    };

    final existing = _drafts[membro.uid];
    if (existing != null) {
      // Sincroniza novas obras vinculadas caso o usuário tenha atribuído uma obra.
      final mergedObras = Map<String, ObraPermissionDraft>.from(
        existing.obraPermissions,
      );
      for (final entry in baseObras.entries) {
        mergedObras.putIfAbsent(entry.key, () => entry.value);
      }
      return MemberPermissionsDraft(
        userId: membro.uid,
        baseOrgModules: baseOrg,
        orgModules: existing.orgModules,
        baseObraPermissions: baseObras,
        obraPermissions: mergedObras,
      );
    }

    return MemberPermissionsDraft(
      userId: membro.uid,
      baseOrgModules: baseOrg,
      orgModules: Set<String>.from(baseOrg),
      baseObraPermissions: baseObras,
      obraPermissions: {
        for (final entry in baseObras.entries)
          entry.key: entry.value.copyWith(
            modules: Set<String>.from(entry.value.modules),
          ),
      },
    );
  }

  void _updateDraft(MemberPermissionsDraft next) {
    setState(() {
      _saveError = null;
      if (next.hasChanges) {
        _drafts[next.userId] = next;
      } else {
        _drafts.remove(next.userId);
      }
    });
  }

  Future<void> _salvarRascunho(MemberPermissionsDraft draft) async {
    if (_isSaving || !draft.hasChanges) return;
    setState(() {
      _isSaving = true;
      _saveError = null;
    });
    try {
      await salvarPermissoesMembro(
        ref: ref,
        construtoraId: widget.construtoraId,
        draft: draft,
      );
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _drafts.remove(draft.userId);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Permissões atualizadas com sucesso.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _salvarTodosRascunhos(List<Membro> membros) async {
    if (_isSaving || _drafts.isEmpty) return;
    setState(() {
      _isSaving = true;
      _saveError = null;
    });
    try {
      final entries = _drafts.values.where((d) => d.hasChanges).toList();
      for (final draft in entries) {
        await salvarPermissoesMembro(
          ref: ref,
          construtoraId: widget.construtoraId,
          draft: draft,
        );
      }
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _drafts.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Permissões da equipe atualizadas.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  List<Membro> _filtrarMembros(List<Membro> membros) {
    final q = _searchQuery.trim().toLowerCase();
    return membros.where((m) {
      if (_filtro == _FiltroListaMembros.personalizados &&
          (m.isAdmin || m.isOwner)) {
        return false;
      }
      if (_filtro == _FiltroListaMembros.admins && !m.isAdmin && !m.isOwner) {
        return false;
      }
      if (q.isEmpty) return true;
      return m.email.toLowerCase().contains(q) ||
          m.displayName.toLowerCase().contains(q) ||
          m.uid.toLowerCase().contains(q);
    }).toList();
  }

  String _nomeExibicao(Membro m) {
    if (m.displayName.trim().isNotEmpty) return m.displayName.trim();
    if (m.email.trim().isNotEmpty) return m.email.trim();
    return 'UID: ${m.uid}';
  }

  @override
  Widget build(BuildContext context) {
    final sigo = context.sigoTheme;
    final membrosAsync = ref.watch(membrosProvider(widget.construtoraId));
    final contagemObras = ref.watch(
      contagemObrasPorMembroProvider(widget.construtoraId),
    );

    return SigoLayout(
      title: 'Permissões de Acesso',
      activeRoute: '/construtoras/${widget.construtoraId}/permissoes',
      child: membrosAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Não foi possível carregar os membros: $err'),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () =>
                    ref.invalidate(membrosProvider(widget.construtoraId)),
                child: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
        data: (membros) {
          final ordenados = List<Membro>.from(membros)
            ..sort((a, b) {
              if (a.isOwner != b.isOwner) return a.isOwner ? -1 : 1;
              if (a.isAdmin != b.isAdmin) return a.isAdmin ? -1 : 1;
              return _nomeExibicao(
                a,
              ).toLowerCase().compareTo(_nomeExibicao(b).toLowerCase());
            });

          final filtrados = _filtrarMembros(ordenados);
          Membro? selecionado;
          if (ordenados.isNotEmpty) {
            selecionado = ordenados.firstWhere(
              (m) => m.uid == _selectedUid,
              orElse: () => filtrados.isNotEmpty ? filtrados.first : ordenados.first,
            );
          }

          final totalChanged = _drafts.values.fold<int>(
            0,
            (sum, d) => sum + d.changedCount,
          );

          return LayoutBuilder(
            builder: (context, constraints) {
              final useSplitView = constraints.maxWidth >= 720;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeaderBar(sigo, useSplitView),
                  const SizedBox(height: 16),
                  Expanded(
                    child: _viewMode == _PermissoesViewMode.matriz
                        ? _buildMatrizView(sigo, ordenados, filtrados)
                        : useSplitView
                        ? _buildDesktopMasterDetail(
                            sigo,
                            filtrados,
                            selecionado,
                            contagemObras,
                          )
                        : _buildMobileView(
                            sigo,
                            filtrados,
                            selecionado,
                            contagemObras,
                          ),
                  ),
                  if (_viewMode == _PermissoesViewMode.matriz &&
                      totalChanged > 0)
                    _buildSaveBar(
                      sigo: sigo,
                      changedCount: totalChanged,
                      onDiscard: () => setState(() {
                        _drafts.clear();
                        _saveError = null;
                      }),
                      onSave: () => _salvarTodosRascunhos(ordenados),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildHeaderBar(SigoThemeExtension sigo, bool isDesktop) {
    final selector = SegmentedButton<_PermissoesViewMode>(
      segments: const [
        ButtonSegment(
          value: _PermissoesViewMode.porMembro,
          icon: Icon(Icons.person_outline, size: 18),
          label: Text('Por Membro'),
        ),
        ButtonSegment(
          value: _PermissoesViewMode.matriz,
          icon: Icon(Icons.grid_on_outlined, size: 18),
          label: Text('Matriz'),
        ),
      ],
      selected: {_viewMode},
      onSelectionChanged: (sel) {
        setState(() {
          _viewMode = sel.first;
          _saveError = null;
        });
      },
    );

    final subtitle = Text(
      'Gerencie o acesso de cada membro aos módulos da empresa e aos loteamentos.',
      style: Theme.of(
        context,
      ).textTheme.bodyMedium?.copyWith(color: sigo.inkSecondary),
    );

    if (isDesktop) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(child: subtitle),
          const SizedBox(width: 16),
          selector,
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [subtitle, const SizedBox(height: 12), selector],
    );
  }

  Widget _buildSearchAndFilters(SigoThemeExtension sigo) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('permissoes-busca-input'),
          controller: _searchController,
          decoration: InputDecoration(
            hintText: 'Buscar por nome ou e-mail...',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                  )
                : null,
          ),
          onChanged: (v) => setState(() => _searchQuery = v),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            ChoiceChip(
              label: const Text('Todos'),
              selected: _filtro == _FiltroListaMembros.todos,
              onSelected: (_) =>
                  setState(() => _filtro = _FiltroListaMembros.todos),
            ),
            ChoiceChip(
              label: const Text('Personalizados'),
              selected: _filtro == _FiltroListaMembros.personalizados,
              onSelected: (_) =>
                  setState(() => _filtro = _FiltroListaMembros.personalizados),
            ),
            ChoiceChip(
              label: const Text('Admins / Donos'),
              selected: _filtro == _FiltroListaMembros.admins,
              onSelected: (_) =>
                  setState(() => _filtro = _FiltroListaMembros.admins),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDesktopMasterDetail(
    SigoThemeExtension sigo,
    List<Membro> filtrados,
    Membro? selecionado,
    Map<String, int> contagemObras,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 290,
          child: Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildSearchAndFilters(sigo),
                  const SizedBox(height: 12),
                  Divider(color: sigo.borderHairline, height: 1),
                  const SizedBox(height: 8),
                  Expanded(
                    child: _buildMembrosList(
                      sigo,
                      filtrados,
                      selecionado?.uid,
                      contagemObras,
                      onSelect: (m) => setState(() {
                        _selectedUid = m.uid;
                        _saveError = null;
                      }),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: selecionado == null
              ? const Center(child: Text('Nenhum membro cadastrado.'))
              : _buildMemberDetailPanel(sigo, selecionado, showBackButton: false),
        ),
      ],
    );
  }

  Widget _buildMobileView(
    SigoThemeExtension sigo,
    List<Membro> filtrados,
    Membro? selecionado,
    Map<String, int> contagemObras,
  ) {
    if (_mobileShowingDetail && selecionado != null) {
      return _buildMemberDetailPanel(sigo, selecionado, showBackButton: true);
    }
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildSearchAndFilters(sigo),
            const SizedBox(height: 12),
            Expanded(
              child: _buildMembrosList(
                sigo,
                filtrados,
                selecionado?.uid,
                contagemObras,
                onSelect: (m) => setState(() {
                  _selectedUid = m.uid;
                  _mobileShowingDetail = true;
                  _saveError = null;
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMembrosList(
    SigoThemeExtension sigo,
    List<Membro> filtrados,
    String? selectedUid,
    Map<String, int> contagemObras, {
    required void Function(Membro) onSelect,
  }) {
    if (filtrados.isEmpty) {
      return const Center(
        child: Text('Nenhum membro corresponde aos filtros.'),
      );
    }

    return ListView.separated(
      itemCount: filtrados.length,
      separatorBuilder: (_, _) => const SizedBox(height: 6),
      itemBuilder: (context, index) {
        final m = filtrados[index];
        final selected = m.uid == selectedUid;
        final isFullAccess = m.isOwner || m.isAdmin;
        final draft = _drafts[m.uid];
        final modCount =
            (draft?.orgModules ?? m.modules.map(normalizeModule).toSet()).length;
        final obraCount = contagemObras[m.uid] ?? 0;

        final resumo = !m.isActive
            ? 'Inativo'
            : isFullAccess
            ? 'Acesso total automático'
            : '$modCount módulo(s) na empresa · $obraCount loteamento(s)';

        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => onSelect(m),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: selected
                  ? sigo.infoBg
                  : sigo.surfaceElevated.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? sigo.actionBlue : sigo.borderHairline,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _nomeExibicao(m),
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: sigo.inkPrimary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (draft != null && draft.hasChanges)
                            Container(
                              width: 8,
                              height: 8,
                              margin: const EdgeInsets.only(left: 6),
                              decoration: BoxDecoration(
                                color: sigo.brandGold,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                      if (m.email.isNotEmpty &&
                          m.displayName.trim().isNotEmpty &&
                          m.email.trim() != m.displayName.trim())
                        Text(
                          m.email,
                          style: TextStyle(
                            fontSize: 12,
                            color: sigo.inkSecondary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      const SizedBox(height: 4),
                      Text(
                        resumo,
                        style: TextStyle(
                          fontSize: 12,
                          color: selected ? sigo.infoInk : sigo.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                RoleChip(
                  papel: RoleChip.papelDe(m.isOwner, m.isAdmin),
                  label: rotuloCargo(m),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMemberDetailPanel(
    SigoThemeExtension sigo,
    Membro membro, {
    required bool showBackButton,
  }) {
    final obrasVinculadas = ref.watch(
      obrasVinculadasProvider((
        construtoraId: widget.construtoraId,
        uid: membro.uid,
      )),
    );
    final draft = _buildDraftFor(membro, obrasVinculadas);
    final isFullAccess = membro.isOwner || membro.isAdmin;
    final canEdit = membro.isActive && !isFullAccess && !_isSaving;

    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Row(
              children: [
                if (showBackButton) ...[
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    tooltip: 'Voltar à lista',
                    onPressed: () =>
                        setState(() => _mobileShowingDetail = false),
                  ),
                  const SizedBox(width: 4),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _nomeExibicao(membro),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: sigo.inkPrimary,
                        ),
                      ),
                      if (membro.email.isNotEmpty)
                        Text(
                          membro.email,
                          style: TextStyle(
                            color: sigo.inkSecondary,
                            fontSize: 13,
                          ),
                        ),
                    ],
                  ),
                ),
                RoleChip(
                  papel: RoleChip.papelDe(membro.isOwner, membro.isAdmin),
                  label: rotuloCargo(membro),
                ),
              ],
            ),
          ),
          Divider(color: sigo.borderHairline, height: 1),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!membro.isActive)
                    _buildBanner(
                      sigo: sigo,
                      bg: sigo.lotPausedBg,
                      ink: sigo.lotPausedInk,
                      icon: Icons.warning_amber_rounded,
                      title: 'Membro inativo na construtora',
                      message:
                          'Ative o vínculo deste membro na tela de Membros antes de conceder permissões.',
                    )
                  else if (isFullAccess)
                    _buildBanner(
                      sigo: sigo,
                      bg: sigo.infoBg,
                      ink: sigo.infoInk,
                      icon: Icons.verified_user_outlined,
                      title: 'Acesso total automático',
                      message:
                          'Administradores e Proprietários têm acesso irrestrito a todos os módulos da organização e dos loteamentos ativos. Para personalizar módulos individuais, altere o cargo para Operário em Membros.',
                    )
                  else ...[
                    // Perfis rápidos
                    Text(
                      'Perfis rápidos (1 clique)',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: sigo.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Aplique uma combinação pronta e ajuste os módulos abaixo se precisar.',
                      style: TextStyle(fontSize: 12, color: sigo.inkSecondary),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final preset in sigoPermissionPresets)
                          Tooltip(
                            message: preset.description,
                            child: ActionChip(
                              key: Key('preset-${preset.id}'),
                              avatar: Icon(preset.icon, size: 16),
                              label: Text(preset.label),
                              onPressed: canEdit
                                  ? () => _updateDraft(draft.applyPreset(preset))
                                  : null,
                            ),
                          ),
                        ActionChip(
                          key: const Key('preset-limpar'),
                          avatar: Icon(
                            Icons.clear_all,
                            size: 16,
                            color: sigo.danger,
                          ),
                          label: Text(
                            'Limpar tudo',
                            style: TextStyle(color: sigo.danger),
                          ),
                          onPressed: canEdit
                              ? () => _updateDraft(draft.clearAll())
                              : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Seção A: Organização
                    Text(
                      'Módulos da Organização (Empresa inteira)',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: sigo.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Módulos ativados aqui liberam o acesso global e também valem automaticamente em todos os loteamentos vinculados a este membro.',
                      style: TextStyle(fontSize: 12, color: sigo.inkSecondary),
                    ),
                    const SizedBox(height: 12),
                    ..._buildOrgCategories(sigo, draft, canEdit),
                    const SizedBox(height: 24),

                    // Seção B: Por loteamento
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Acesso por Loteamento / Obra',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: sigo.inkPrimary,
                                    ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Ajuste módulos específicos para cada loteamento onde o membro atua.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: sigo.inkSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: _isSaving
                              ? null
                              : () => AtribuirObraDialog.show(
                                  context: context,
                                  construtoraId: widget.construtoraId,
                                  membro: membro,
                                ),
                          icon: const Icon(Icons.add_location_alt_outlined, size: 18),
                          label: const Text('Vincular loteamento'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (obrasVinculadas.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: sigo.surfaceElevated,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: sigo.borderHairline),
                        ),
                        child: Text(
                          'Este membro ainda não está vinculado a nenhum loteamento. Clique em "Vincular loteamento" acima para liberar acesso operacional de canteiro.',
                          style: TextStyle(color: sigo.inkSecondary),
                        ),
                      )
                    else
                      ...obrasVinculadas.map(
                        (entry) => _buildObraCard(
                          sigo: sigo,
                          obra: entry.obra,
                          draft: draft,
                          canEdit: canEdit,
                        ),
                      ),
                  ],
                  if (_saveError != null) ...[
                    const SizedBox(height: 16),
                    _buildBanner(
                      sigo: sigo,
                      bg: sigo.lotDelayedBg,
                      ink: sigo.lotDelayedInk,
                      icon: Icons.error_outline,
                      title: 'Não foi possível salvar',
                      message: _saveError!,
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (!isFullAccess && membro.isActive && draft.hasChanges)
            _buildSaveBar(
              sigo: sigo,
              changedCount: draft.changedCount,
              onDiscard: () => _updateDraft(draft.discard()),
              onSave: () => _salvarRascunho(draft),
            ),
        ],
      ),
    );
  }

  List<Widget> _buildOrgCategories(
    SigoThemeExtension sigo,
    MemberPermissionsDraft draft,
    bool canEdit,
  ) {
    final widgets = <Widget>[];
    for (final cat in SigoModuleCategory.values) {
      final mods = sigoOrgModules.where((m) => m.category == cat).toList();
      if (mods.isEmpty) continue;
      widgets.add(
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: sigo.surfaceElevated.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: sigo.borderHairline),
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                  child: Row(
                    children: [
                      Icon(cat.icon, size: 18, color: sigo.actionBlue),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          cat.label,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: sigo.inkPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(color: sigo.borderHairline, height: 1),
                for (var i = 0; i < mods.length; i++) ...[
                  SwitchListTile(
                    key: Key('org-switch-${mods[i].key}'),
                    secondary: Icon(mods[i].icon, color: sigo.inkSecondary),
                    title: Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          mods[i].label,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: sigo.inkPrimary,
                          ),
                        ),
                        _scopeBadge(
                          sigo,
                          mods[i].scope == SigoModuleScope.organizacao
                              ? 'Empresa'
                              : 'Empresa + Obra',
                        ),
                      ],
                    ),
                    subtitle: Text(
                      mods[i].description,
                      style: TextStyle(fontSize: 12, color: sigo.inkSecondary),
                    ),
                    value: draft.orgModules.contains(mods[i].key),
                    onChanged: canEdit
                        ? (val) => _updateDraft(
                            draft.toggleOrgModule(mods[i].key, val),
                          )
                        : null,
                  ),
                  if (i < mods.length - 1)
                    Divider(color: sigo.borderHairline, height: 1),
                ],
              ],
            ),
          ),
        ),
      );
    }
    return widgets;
  }

  Widget _buildObraCard({
    required SigoThemeExtension sigo,
    required Obra obra,
    required MemberPermissionsDraft draft,
    required bool canEdit,
  }) {
    final obraDraft = draft.obraPermissions[obra.id];
    if (obraDraft == null) return const SizedBox.shrink();
    final isObraAdmin = obraDraft.role == 'admin';
    final nomeObra = obra.name.trim().isNotEmpty
        ? obra.name
        : 'Loteamento ${obra.id}';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: sigo.surfaceElevated.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: sigo.borderHairline),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
        initiallyExpanded: true,
        shape: const Border(),
        title: Text(
          nomeObra,
          style: TextStyle(fontWeight: FontWeight.w700, color: sigo.inkPrimary),
        ),
        subtitle: Text(
          isObraAdmin
              ? 'Admin do loteamento (acesso total nesta obra)'
              : '${obraDraft.modules.length} módulo(s) específico(s)',
          style: TextStyle(fontSize: 12, color: sigo.inkSecondary),
        ),
        trailing: SizedBox(
          width: 190,
          child: DropdownButtonFormField<String>(
            key: Key('obra-role-${obra.id}'),
            initialValue: obraDraft.role,
            isExpanded: true,
            decoration: const InputDecoration(
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            ),
            items: const [
              DropdownMenuItem(value: 'operario', child: Text('Operário')),
              DropdownMenuItem(
                value: 'admin',
                child: Text('Admin do loteamento'),
              ),
            ],
            onChanged: canEdit
                ? (val) {
                    if (val != null) {
                      _updateDraft(draft.setObraRole(obra.id, val));
                    }
                  }
                : null,
          ),
        ),
        children: [
          Divider(color: sigo.borderHairline, height: 1),
          for (final mod in sigoObraModules)
            Builder(
              builder: (context) {
                final inheritedFromOrg = draft.orgModules.contains(mod.key);
                final effectiveValue =
                    isObraAdmin ||
                    inheritedFromOrg ||
                    obraDraft.modules.contains(mod.key);
                return SwitchListTile(
                  key: Key('obra-${obra.id}-switch-${mod.key}'),
                  dense: true,
                  secondary: Icon(mod.icon, size: 20, color: sigo.inkSecondary),
                  title: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(mod.label),
                      if (inheritedFromOrg && !isObraAdmin)
                        _scopeBadge(sigo, 'Herdado da organização'),
                    ],
                  ),
                  value: effectiveValue,
                  onChanged: (canEdit && !isObraAdmin && !inheritedFromOrg)
                      ? (val) => _updateDraft(
                          draft.toggleObraModule(obra.id, mod.key, val),
                        )
                      : null,
                );
              },
            ),
        ],
        ),
      ),
    );
  }

  Widget _buildMatrizView(
    SigoThemeExtension sigo,
    List<Membro> todosMembros,
    List<Membro> filtrados,
  ) {
    final orgMods = sigoOrgModules;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildSearchAndFilters(sigo),
            const SizedBox(height: 12),
            Expanded(
              child: filtrados.isEmpty
                  ? const Center(child: Text('Nenhum membro encontrado.'))
                  : SingleChildScrollView(
                      scrollDirection: Axis.vertical,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columns: [
                            const DataColumn(label: Text('Membro')),
                            const DataColumn(label: Text('Cargo')),
                            for (final mod in orgMods)
                              DataColumn(
                                label: Tooltip(
                                  message: mod.label,
                                  child: Text(mod.shortLabel),
                                ),
                              ),
                          ],
                          rows: [
                            for (final m in filtrados)
                              _buildMatrizRow(
                                sigo: sigo,
                                membro: m,
                                orgMods: orgMods,
                              ),
                          ],
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  DataRow _buildMatrizRow({
    required SigoThemeExtension sigo,
    required Membro membro,
    required List<SigoModuleDefinition> orgMods,
  }) {
    final obrasVinculadas = ref.watch(
      obrasVinculadasProvider((
        construtoraId: widget.construtoraId,
        uid: membro.uid,
      )),
    );
    final draft = _buildDraftFor(membro, obrasVinculadas);
    final isFullAccess = membro.isOwner || membro.isAdmin;
    final canEdit = membro.isActive && !isFullAccess && !_isSaving;

    return DataRow(
      cells: [
        DataCell(
          Text(
            _nomeExibicao(membro),
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: sigo.inkPrimary,
            ),
          ),
          onTap: () => setState(() {
            _selectedUid = membro.uid;
            _viewMode = _PermissoesViewMode.porMembro;
            _mobileShowingDetail = true;
          }),
        ),
        DataCell(
          RoleChip(
            papel: RoleChip.papelDe(membro.isOwner, membro.isAdmin),
            label: rotuloCargo(membro),
          ),
        ),
        for (final mod in orgMods)
          DataCell(
            isFullAccess
                ? Tooltip(
                    message: 'Acesso total automático',
                    child: Icon(
                      Icons.verified_user,
                      size: 18,
                      color: sigo.brandGold,
                    ),
                  )
                : Checkbox(
                    key: Key('matriz-${membro.uid}-${mod.key}'),
                    value: draft.orgModules.contains(mod.key),
                    onChanged: canEdit
                        ? (val) => _updateDraft(
                            draft.toggleOrgModule(mod.key, val ?? false),
                          )
                        : null,
                  ),
          ),
      ],
    );
  }

  Widget _scopeBadge(SigoThemeExtension sigo, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: sigo.infoBg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: sigo.infoInk,
        ),
      ),
    );
  }

  Widget _buildBanner({
    required SigoThemeExtension sigo,
    required Color bg,
    required Color ink,
    required IconData icon,
    required String title,
    required String message,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ink.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: ink, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(fontWeight: FontWeight.bold, color: ink),
                ),
                const SizedBox(height: 2),
                Text(message, style: TextStyle(fontSize: 13, color: ink)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSaveBar({
    required SigoThemeExtension sigo,
    required int changedCount,
    required VoidCallback onDiscard,
    required VoidCallback onSave,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: sigo.surfaceElevated,
        border: Border(top: BorderSide(color: sigo.borderHairline)),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          Text(
            '$changedCount alteração(ões) não salva(s)',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: sigo.inkPrimary,
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton(
                onPressed: _isSaving ? null : onDiscard,
                child: const Text('Descartar'),
              ),
              FilledButton(
                key: const Key('permissoes-salvar-btn'),
                onPressed: _isSaving ? null : onSave,
                child: _isSaving
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: sigo.onAccent,
                        ),
                      )
                    : const Text('Salvar permissões'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
