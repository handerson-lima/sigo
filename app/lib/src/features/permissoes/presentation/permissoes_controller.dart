import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/contracts.dart';
import '../../../core/sigo_modules.dart';
import '../../construtoras/presentation/membros_providers.dart';
import '../data/permissoes_repository.dart';

/// Rascunho editável de permissões de um membro em uma obra.
@immutable
class ObraPermissionDraft {
  final String role;
  final Set<String> modules;
  final bool isActive;

  const ObraPermissionDraft({
    required this.role,
    required this.modules,
    this.isActive = true,
  });

  ObraPermissionDraft copyWith({
    String? role,
    Set<String>? modules,
    bool? isActive,
  }) {
    return ObraPermissionDraft(
      role: role ?? this.role,
      modules: modules ?? this.modules,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ObraPermissionDraft &&
          runtimeType == other.runtimeType &&
          role == other.role &&
          isActive == other.isActive &&
          setEquals(modules, other.modules);

  @override
  int get hashCode => Object.hash(role, isActive, Object.hashAllUnordered(modules));
}

/// Estado local da edição de permissões de um membro específico.
@immutable
class MemberPermissionsDraft {
  final String userId;
  final Set<String> baseOrgModules;
  final Set<String> orgModules;
  final Map<String, ObraPermissionDraft> baseObraPermissions;
  final Map<String, ObraPermissionDraft> obraPermissions;

  const MemberPermissionsDraft({
    required this.userId,
    required this.baseOrgModules,
    required this.orgModules,
    required this.baseObraPermissions,
    required this.obraPermissions,
  });

  int get changedOrgCount {
    final added = orgModules.difference(baseOrgModules).length;
    final removed = baseOrgModules.difference(orgModules).length;
    return added + removed;
  }

  Map<String, ObraPermissionDraft> get changedObras {
    final changed = <String, ObraPermissionDraft>{};
    for (final entry in obraPermissions.entries) {
      final base = baseObraPermissions[entry.key];
      if (base == null || base != entry.value) {
        changed[entry.key] = entry.value;
      }
    }
    return changed;
  }

  int get changedCount {
    var count = changedOrgCount;
    for (final entry in obraPermissions.entries) {
      final base = baseObraPermissions[entry.key];
      if (base == null) {
        count += entry.value.modules.length;
        continue;
      }
      if (base.role != entry.value.role) count++;
      if (base.isActive != entry.value.isActive) count++;
      count += entry.value.modules.difference(base.modules).length;
      count += base.modules.difference(entry.value.modules).length;
    }
    return count;
  }

  bool get hasChanges => changedCount > 0;

  MemberPermissionsDraft toggleOrgModule(String moduleKey, bool enabled) {
    final normalized = normalizeModule(moduleKey);
    final next = Set<String>.from(orgModules);
    if (enabled) {
      next.add(normalized);
    } else {
      next.remove(normalized);
    }
    return MemberPermissionsDraft(
      userId: userId,
      baseOrgModules: baseOrgModules,
      orgModules: next,
      baseObraPermissions: baseObraPermissions,
      obraPermissions: obraPermissions,
    );
  }

  MemberPermissionsDraft toggleObraModule(
    String obraId,
    String moduleKey,
    bool enabled,
  ) {
    final current = obraPermissions[obraId];
    if (current == null) return this;
    final normalized = normalizeModule(moduleKey);
    final nextMods = Set<String>.from(current.modules);
    if (enabled) {
      nextMods.add(normalized);
    } else {
      nextMods.remove(normalized);
    }
    final nextMap = Map<String, ObraPermissionDraft>.from(obraPermissions);
    nextMap[obraId] = current.copyWith(modules: nextMods);
    return MemberPermissionsDraft(
      userId: userId,
      baseOrgModules: baseOrgModules,
      orgModules: orgModules,
      baseObraPermissions: baseObraPermissions,
      obraPermissions: nextMap,
    );
  }

  MemberPermissionsDraft setObraRole(String obraId, String role) {
    final current = obraPermissions[obraId];
    if (current == null) return this;
    final nextMap = Map<String, ObraPermissionDraft>.from(obraPermissions);
    nextMap[obraId] = current.copyWith(role: role);
    return MemberPermissionsDraft(
      userId: userId,
      baseOrgModules: baseOrgModules,
      orgModules: orgModules,
      baseObraPermissions: baseObraPermissions,
      obraPermissions: nextMap,
    );
  }

  MemberPermissionsDraft applyPreset(SigoPermissionPreset preset) {
    final nextOrg = preset.orgModules.map(normalizeModule).toSet();
    final nextObras = <String, ObraPermissionDraft>{};
    for (final entry in obraPermissions.entries) {
      nextObras[entry.key] = entry.value.copyWith(
        modules: preset.obraModules.map(normalizeModule).toSet(),
      );
    }
    return MemberPermissionsDraft(
      userId: userId,
      baseOrgModules: baseOrgModules,
      orgModules: nextOrg,
      baseObraPermissions: baseObraPermissions,
      obraPermissions: nextObras,
    );
  }

  MemberPermissionsDraft clearAll() {
    final nextObras = <String, ObraPermissionDraft>{};
    for (final entry in obraPermissions.entries) {
      nextObras[entry.key] = entry.value.copyWith(
        role: 'operario',
        modules: <String>{},
      );
    }
    return MemberPermissionsDraft(
      userId: userId,
      baseOrgModules: baseOrgModules,
      orgModules: <String>{},
      baseObraPermissions: baseObraPermissions,
      obraPermissions: nextObras,
    );
  }

  MemberPermissionsDraft discard() {
    return MemberPermissionsDraft(
      userId: userId,
      baseOrgModules: baseOrgModules,
      orgModules: Set<String>.from(baseOrgModules),
      baseObraPermissions: baseObraPermissions,
      obraPermissions: {
        for (final entry in baseObraPermissions.entries)
          entry.key: entry.value.copyWith(
            modules: Set<String>.from(entry.value.modules),
          ),
      },
    );
  }
}

/// Salva o rascunho de permissões e invalida todos os providers dependentes.
Future<void> salvarPermissoesMembro({
  required WidgetRef ref,
  required String construtoraId,
  required MemberPermissionsDraft draft,
}) async {
  final repo = ref.read(permissoesRepositoryProvider);
  final changedOrg = draft.changedOrgCount > 0;
  final changedObras = draft.changedObras;

  await repo.setMemberPermissions(
    construtoraId: construtoraId,
    userId: draft.userId,
    construtoraModules: changedOrg ? (draft.orgModules.toList()..sort()) : null,
    obraPermissions: changedObras.isEmpty
        ? null
        : {
            for (final entry in changedObras.entries)
              entry.key: ObraPermissionPatch(
                role: entry.value.role,
                modules: entry.value.modules.toList()..sort(),
                isActive: entry.value.isActive,
              ),
          },
  );

  ref.invalidate(membrosProvider(construtoraId));
  ref.invalidate(
    memberDetalheProvider((construtoraId: construtoraId, uid: draft.userId)),
  );
  ref.invalidate(obrasVinculadasProvider((construtoraId: construtoraId, uid: draft.userId)));
  ref.invalidate(uidObrasPorMembroProvider(construtoraId));
  ref.invalidate(contagemObrasPorMembroProvider(construtoraId));
  for (final obraId in changedObras.keys) {
    ref.invalidate(
      obraMembersProvider((construtoraId: construtoraId, obraId: obraId)),
    );
  }
}
