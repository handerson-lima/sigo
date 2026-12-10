import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/sigo_modules.dart';
import '../../../design_system/sigo_theme.dart';
import '../../authentication/data/user_repository.dart';
import '../../obras/data/obra_members_repository.dart';
import '../../obras/domain/obra.dart';
import '../../obras/domain/obra_member.dart';
import '../../permissoes/routing/permissoes_routes.dart';
import '../data/membros_repository.dart';
import '../domain/construtora_member.dart';
import '../domain/membro.dart';
import 'membros_providers.dart';
import 'widgets/atribuir_obra_dialog.dart';
import 'widgets/obra_vinculo_row.dart';
import 'widgets/role_chip.dart';
import 'widgets/trocar_cargo_dialog.dart';
import 'widgets/trocar_papel_dialog.dart';

/// Detalhe do membro (8.3): somente leitura.
///
/// Responsivo: `BottomSheet` arrastável ~70% no mobile (`<800px`) ou
/// `Dialog` 480px no desktop (`>=800px`, breakpoint da Intent: 800 = desktop).
/// Sem escrita; ações dos epics 9/10 ficam desabilitadas.
class MemberDetalheSheet extends ConsumerWidget {
  final String construtoraId;
  final Membro membro;

  const MemberDetalheSheet({
    super.key,
    required this.construtoraId,
    required this.membro,
  });

  static Future<void> show({
    required BuildContext context,
    required String construtoraId,
    required Membro membro,
  }) {
    final sheet = MemberDetalheSheet(
      construtoraId: construtoraId,
      membro: membro,
    );
    final sigo = context.sigoTheme;
    final isDesktop = MediaQuery.sizeOf(context).width >= 800;
    if (isDesktop) {
      return showDialog<void>(
        context: context,
        builder: (context) => Dialog(
          backgroundColor: sigo.surfaceRaised,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: sigo.borderHairline),
          ),
          child: SizedBox(
            width: 480,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.85,
              ),
              child: SingleChildScrollView(child: sheet),
            ),
          ),
        ),
      );
    }
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: sigo.surfaceRaised,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.7,
          ),
          child: SingleChildScrollView(child: sheet),
        ),
      ),
    );
  }

  String get _titulo {
    final email = membro.email.trim();
    return email.isNotEmpty ? email : 'UID: ${membro.uid}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final sigo = context.sigoTheme;
    final key = (construtoraId: construtoraId, uid: membro.uid);
    final vinculoAsync = ref.watch(memberDetalheProvider(key));
    final meta = ref.watch(contagemObrasMetaProvider(construtoraId));
    final contagem = ref.watch(contagemObrasPorMembroProvider(construtoraId));
    final obrasVinculadas = ref.watch(obrasVinculadasProvider(key));

    final cargoLista = rotuloCargo(membro);
    final count = contagem[membro.uid] ?? 0;
    final vinculo = vinculoAsync.value;
    final cargoA11y = vinculo == null
        ? cargoLista
        : rotuloCargoFlags(isOwner: vinculo.isOwner, isAdmin: vinculo.isAdmin);
    final statusLabel = vinculo == null
        ? ''
        : ', ${rotuloStatusVinculo(vinculo.isActive)}';
    final obrasA11y = meta.carregando
        ? 'carregando loteamentos'
        : (meta.erro && count == 0)
        ? 'erro ao carregar loteamentos'
        : textoContagemObras(count);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Semantics(
        label: '$_titulo, $cargoA11y, $obrasA11y$statusLabel',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Detalhe de $_titulo',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: sigo.inkPrimary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  autofocus: true,
                  icon: Icon(Icons.close, color: sigo.inkSecondary),
                  tooltip: 'Fechar',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Vínculo construtora',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: sigo.inkPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              elevation: 0,
              color: sigo.surfaceElevated,
              margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: sigo.borderHairline),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: _blocoVinculo(context, ref, key, vinculoAsync),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Loteamentos vinculados',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: sigo.inkPrimary,
              ),
            ),
            const SizedBox(height: 4),
            _blocoObras(context, ref, meta, obrasVinculadas),
            const SizedBox(height: 16),
            Text(
              'Ações',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: sigo.inkPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Builder(
              builder: (context) {
                final isDev = ref.watch(trustedDevProvider).value == true;
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonal(
                      style: FilledButton.styleFrom(
                        backgroundColor: sigo.actionBlue,
                        foregroundColor: sigo.onAccent,
                        disabledBackgroundColor: sigo.borderHairline,
                        disabledForegroundColor: sigo.inkDisabled,
                      ),
                      onPressed: vinculo?.isActive == true
                          ? () => AtribuirObraDialog.show(
                              context: context,
                              construtoraId: construtoraId,
                              membro: membro,
                            )
                          : null,
                      child: const Text('Atribuir ao loteamento'),
                    ),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: sigo.inkPrimary,
                        side: BorderSide(color: sigo.borderHairline),
                      ),
                      onPressed: vinculo?.isActive == true
                          ? () {
                              Navigator.of(context).pop();
                              context.go(
                                PermissoesPaths.forConstrutora(
                                  construtoraId,
                                  uid: membro.uid,
                                ),
                              );
                            }
                          : null,
                      child: const Text('Gerenciar permissões'),
                    ),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: sigo.inkPrimary,
                        side: BorderSide(color: sigo.borderHairline),
                      ),
                      onPressed: vinculo != null
                          ? () => _mostrarTrocarCargoDialog(
                              context,
                              ref,
                              vinculo,
                              isDev,
                            )
                          : null,
                      child: const Text('Trocar cargo'),
                    ),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: sigo.danger,
                        side: BorderSide(
                          color: sigo.danger.withValues(alpha: 0.5),
                        ),
                      ),
                      onPressed: vinculo?.isActive == true
                          ? () => _confirmarDesativar(
                              context,
                              ref,
                              vinculo!,
                              obrasVinculadas.map((e) => e.obra).toList(),
                            )
                          : null,
                      child: const Text('Desativar'),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _blocoVinculo(
    BuildContext context,
    WidgetRef ref,
    MemberDetalheKey key,
    AsyncValue<ConstrutoraMember?> vinculoAsync,
  ) {
    return vinculoAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      ),
      error: (err, stack) => _vinculoErro(context, ref, key),
      data: (member) {
        if (member == null) {
          return Text(
            'Membro não encontrado.',
            style: Theme.of(context).textTheme.bodyMedium,
          );
        }
        final theme = Theme.of(context);
        final sigo = context.sigoTheme;
        final cargo = rotuloCargoFlags(
          isOwner: member.isOwner,
          isAdmin: member.isAdmin,
        );
        final status = rotuloStatusVinculo(member.isActive);
        final desde = 'Desde ${formatarJoinedAt(member.joinedAt)}';

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ExcludeSemantics(
                  child: RoleChip(
                    papel: RoleChip.papelDe(member.isOwner, member.isAdmin),
                    label: cargo,
                  ),
                ),
                _statusChip(sigo, status, member.isActive),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              desde,
              style: theme.textTheme.bodySmall?.copyWith(
                color: sigo.inkSecondary,
              ),
            ),
            const SizedBox(height: 8),
            if (member.isOwner || member.isAdmin)
              Text(
                'Acesso na empresa: Total automático',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: sigo.infoInk,
                  fontWeight: FontWeight.w600,
                ),
              )
            else if (member.modules.isEmpty)
              Text(
                'Acesso na empresa: Nenhum módulo global',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: sigo.inkSecondary,
                ),
              )
            else
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final mod in member.modules)
                    Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text(
                        sigoModuleByKey(mod)?.shortLabel ?? mod,
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                ],
              ),
            if (!member.isActive) ...[
              const SizedBox(height: 8),
              Semantics(
                label: 'Ative na construtora primeiro',
                excludeSemantics: true,
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 18,
                      color: sigo.lotPausedInk,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Ative na construtora primeiro',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: sigo.lotPausedInk,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _vinculoErro(
    BuildContext context,
    WidgetRef ref,
    MemberDetalheKey key,
  ) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Não foi possível carregar o vínculo.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => ref.invalidate(memberDetalheProvider(key)),
            child: const Text('Tentar novamente'),
          ),
        ),
      ],
    );
  }

  Widget _statusChip(SigoThemeExtension sigo, String status, bool ativo) {
    final bg = ativo ? sigo.lotOnTimeBg : sigo.surfaceBase;
    final border = ativo
        ? sigo.lotOnTimeInk.withValues(alpha: 0.35)
        : sigo.borderHairline;
    final ink = ativo ? sigo.lotOnTimeInk : sigo.inkSecondary;
    final icon = ativo
        ? Icons.check_circle_outline
        : Icons.remove_circle_outline;
    return Semantics(
      label: status,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: ink),
            const SizedBox(width: 4),
            Text(
              status,
              style: TextStyle(
                color: ink,
                fontWeight: FontWeight.bold,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _blocoObras(
    BuildContext context,
    WidgetRef ref,
    ({bool carregando, bool erro}) meta,
    List<({Obra obra, ObraMember vinculo})> obrasVinculadas,
  ) {
    final theme = Theme.of(context);

    if (meta.erro) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Não foi possível carregar os loteamentos.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => _retryObras(ref),
              child: const Text('Tentar novamente'),
            ),
          ),
        ],
      );
    }
    if (meta.carregando) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    if (obrasVinculadas.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: ObraVinculoVazio(),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final entry in obrasVinculadas)
          ObraVinculoRow(
            obra: entry.obra,
            vinculo: entry.vinculo,
            onTrocarPapel: () => _mostrarTrocarPapelDialog(
              context,
              ref,
              entry.obra,
              entry.vinculo,
            ),
            onRemover: () =>
                _confirmarRemocao(context, ref, entry.obra, entry.vinculo),
          ),
      ],
    );
  }

  void _retryObras(WidgetRef ref) {
    final conhecidas = <String>{};
    for (final origem in [
      ref.read(obrasAtivasProvider(construtoraId)).value,
      ref.read(obrasDaConstrutoraProvider(construtoraId)).value,
    ]) {
      for (final obra in origem ?? const <Obra>[]) {
        conhecidas.add(obra.id);
      }
    }
    ref.invalidate(obrasDaConstrutoraProvider(construtoraId));
    ref.invalidate(obrasAtivasProvider(construtoraId));
    for (final obraId in conhecidas) {
      ref.invalidate(
        obraMembersProvider((construtoraId: construtoraId, obraId: obraId)),
      );
    }
  }

  Future<void> _mostrarTrocarPapelDialog(
    BuildContext context,
    WidgetRef ref,
    Obra obra,
    ObraMember vinculo,
  ) async {
    final email = membro.email.trim();
    final identificador = email.isNotEmpty ? email : 'UID: ${membro.uid}';
    final obraNome = obra.name.trim().isNotEmpty
        ? obra.name
        : 'Loteamento ${obra.id}';
    await TrocarPapelDialog.show(
      context: context,
      construtoraId: construtoraId,
      obraId: obra.id,
      obraNome: obraNome,
      userId: membro.uid,
      membroIdentificador: identificador,
      isAdminAtual: vinculo.isAdmin,
      modulesAtuais: List<String>.from(vinculo.modules),
    );
    // Providers já invalidados dentro do TrocarPapelDialog em caso de sucesso.
  }

  // -------------------------------------------------------------------------
  // Epic 10.3 — Trocar cargo na construtora
  // -------------------------------------------------------------------------

  Future<void> _mostrarTrocarCargoDialog(
    BuildContext context,
    WidgetRef ref,
    ConstrutoraMember vinculo,
    bool isDev,
  ) async {
    final email = membro.email.trim();
    final identificador = email.isNotEmpty ? email : 'UID: ${membro.uid}';

    // Determina o cargo atual como string: owner > admin > operario.
    final String cargoAtual;
    if (vinculo.isOwner) {
      cargoAtual = 'owner';
    } else if (vinculo.isAdmin) {
      cargoAtual = 'admin';
    } else {
      cargoAtual = 'operario';
    }

    final sucesso = await TrocarCargoDialog.show(
      context: context,
      construtoraId: construtoraId,
      userId: membro.uid,
      membroIdentificador: identificador,
      cargoAtual: cargoAtual,
      isDev: isDev,
    );

    // Providers já invalidados dentro do TrocarCargoDialog em caso de sucesso.
    if (sucesso == true && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Cargo atualizado.')));
    }
  }

  // -------------------------------------------------------------------------
  // Epic 10.3 — Desativar membro da construtora
  // -------------------------------------------------------------------------

  Future<void> _confirmarDesativar(
    BuildContext context,
    WidgetRef ref,
    ConstrutoraMember vinculo,
    List<Obra> obrasAfetadas,
  ) async {
    final email = membro.email.trim();
    final identificador = email.isNotEmpty ? email : 'UID: ${membro.uid}';

    // Texto da lista de obras afetadas.
    final String textoObras;
    if (obrasAfetadas.isEmpty) {
      textoObras = 'Nenhum loteamento vinculado.';
    } else {
      final nomes = obrasAfetadas
          .map((o) => o.name.trim().isNotEmpty ? o.name : 'Loteamento ${o.id}')
          .join('\n• ');
      textoObras = '• $nomes';
    }

    final sigo = context.sigoTheme;
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: sigo.surfaceRaised,
        title: Text('Desativar $identificador?'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$identificador perderá acesso imediato à construtora'
                '${obrasAfetadas.isNotEmpty ? ' e aos loteamentos abaixo' : ''}.',
              ),
              if (obrasAfetadas.isNotEmpty) ...[
                const SizedBox(height: 8),
                const Text(
                  'Loteamentos afetados:',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(textoObras),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: sigo.danger,
              foregroundColor: sigo.isDark
                  ? sigo.surfaceBase
                  : sigo.surfaceRaised,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Desativar'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;
    if (!context.mounted) return;

    // Indicador de progresso.
    bool progressVisible = true;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          backgroundColor: sigo.surfaceRaised,
          content: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 16),
              Text('Desativando...'),
            ],
          ),
        ),
      ),
    ).then((_) => progressVisible = false);

    String? erroFinal;

    try {
      final obraMembersRepo = ref.read(obraMembersRepositoryProvider);
      final membrosRepo = ref.read(membrosRepositoryProvider);

      // N chamadas setMembership em paralelo (uma por obra).
      final futures = obrasAfetadas.map(
        (obra) => obraMembersRepo
            .setMembership(
              construtoraId: construtoraId,
              obraId: obra.id,
              userId: vinculo.userId,
              role: vinculo.isAdmin ? 'admin' : 'operario',
              modules: const [],
              isActive: false,
            )
            .catchError((e) {
              erroFinal ??= e.toString().replaceFirst('Exception: ', '');
            }),
      );

      await Future.wait(futures, eagerError: false);

      // Desativa o vínculo na construtora (papel atual preservado).
      final cargoAtual = vinculo.isOwner
          ? 'owner'
          : vinculo.isAdmin
          ? 'admin'
          : 'operario';
      await membrosRepo.setCargo(
        construtoraId,
        vinculo.userId,
        cargoAtual,
        isActive: false,
      );

      // Invalida providers.
      ref.invalidate(membrosProvider(construtoraId));
      ref.invalidate(
        memberDetalheProvider((
          construtoraId: construtoraId,
          uid: vinculo.userId,
        )),
      );
    } catch (e) {
      erroFinal ??= e.toString().replaceFirst('Exception: ', '');
    } finally {
      if (context.mounted && progressVisible) {
        Navigator.of(context).pop();
      }
    }

    if (!context.mounted) return;

    if (erroFinal != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(erroFinal!)));
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Membro desativado.')));
    }
  }

  Future<void> _confirmarRemocao(
    BuildContext context,
    WidgetRef ref,
    Obra obra,
    ObraMember vinculo,
  ) async {
    final email = membro.email.trim();
    final identificador = email.isNotEmpty ? email : 'UID: ${membro.uid}';
    final obraNome = obra.name.trim().isNotEmpty
        ? obra.name
        : 'Loteamento ${obra.id}';

    final sigo = context.sigoTheme;
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: sigo.surfaceRaised,
        title: Text('Remover de $obraNome?'),
        content: Text(
          'Remover $identificador de $obraNome? '
          'Ele perde acesso imediato; diários preservados.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: sigo.danger,
              foregroundColor: sigo.isDark
                  ? sigo.surfaceBase
                  : sigo.surfaceRaised,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remover'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;
    if (!context.mounted) return;

    try {
      await ref
          .read(obraMembersRepositoryProvider)
          .setMembership(
            construtoraId: construtoraId,
            obraId: obra.id,
            userId: vinculo.userId,
            role: vinculo.isAdmin ? 'admin' : 'operario',
            modules: List<String>.from(vinculo.modules),
            isActive: false,
          );

      ref.invalidate(membrosProvider(construtoraId));
      ref.invalidate(
        obraMembersProvider((construtoraId: construtoraId, obraId: obra.id)),
      );

      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Removido de $obraNome.')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }
}
