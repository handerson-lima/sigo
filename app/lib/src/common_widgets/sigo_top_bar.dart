import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/authentication/data/auth_repository.dart';
import '../features/notifications/presentation/notifications_button.dart';
import '../features/loteamentos/data/loteamento_repository.dart';
import '../features/obras/presentation/current_permissions_provider.dart';
import '../sync/sync_indicator.dart';
import '../design_system/sigo_theme.dart';
import '../design_system/sigo_theme_mode_provider.dart';
import 'sidebar_state.dart';

enum _SigoAvatarMenuAction { changePassword }

class SigoTopBar extends ConsumerWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;
  final String? activeRoute;

  const SigoTopBar({
    super.key,
    required this.title,
    this.actions,
    this.activeRoute,
  });

  @override
  Size get preferredSize => const Size.fromHeight(60);

  String? _resolveRoute(BuildContext context) {
    if (activeRoute != null && activeRoute!.isNotEmpty) return activeRoute;
    try {
      return GoRouterState.of(context).uri.toString();
    } catch (_) {
      return null;
    }
  }

  bool _canPop(BuildContext context) {
    try {
      return context.canPop();
    } catch (_) {
      try {
        return Navigator.of(context).canPop();
      } catch (_) {
        return false;
      }
    }
  }

  void _pop(BuildContext context) {
    try {
      context.pop();
    } catch (_) {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateChangesProvider);
    final user = authState.value;
    final email = user?.email ?? '';
    final initial = email.isNotEmpty ? email[0].toUpperCase() : 'U';

    final route = _resolveRoute(context);
    String? cId;
    String? oId;
    String? switcherScopeId;
    var isObraContext = false;
    if (route != null) {
      final uri = Uri.tryParse(route);
      final segments = uri?.pathSegments ?? [];
      if (segments.length >= 2 &&
          segments[0] == 'construtoras' &&
          segments[1].isNotEmpty) {
        cId = segments[1];
        if (segments.length >= 4 &&
            segments[2] == 'obra' &&
            segments[3].isNotEmpty) {
          isObraContext = true;
          oId = segments[3];
          switcherScopeId = oId;
        } else if (segments.length >= 4 &&
            segments[2] == 'loteamentos' &&
            segments[3].isNotEmpty &&
            segments[3] != 'import' &&
            segments[3] != 'draft') {
          switcherScopeId = segments[3];
          oId =
              ref
                  .watch(
                    effectiveLoteamentoObraIdProvider((
                      construtoraId: cId,
                      loteamentoId: switcherScopeId,
                    )),
                  )
                  .value ??
              switcherScopeId;
        }
      }
    }

    final hasBack = _canPop(context);
    final hasDrawer = Scaffold.maybeOf(context)?.hasDrawer ?? false;
    final isSidebarCollapsed = ref.watch(sidebarCollapsedProvider);

    void handleMenuPressed() {
      if (hasDrawer) {
        Scaffold.of(context).openDrawer();
      } else {
        ref.read(sidebarCollapsedProvider.notifier).toggle();
      }
    }

    final sigo = context.sigoTheme;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isCompact = screenWidth < 900;
    final isNarrow = screenWidth <= 600;

    return AppBar(
      backgroundColor: Colors.transparent,
      flexibleSpace: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [sigo.headerStart, sigo.headerEnd],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          border: sigo.isDark
              ? Border(bottom: BorderSide(color: sigo.borderHairline))
              : null,
        ),
      ),
      elevation: 0,
      centerTitle: false,
      titleSpacing: isNarrow ? 4 : 8,
      iconTheme: IconThemeData(color: sigo.focusHeader),
      leadingWidth: hasBack ? 96 : 56,
      leading: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            key: const Key('sigo-hamburger-button'),
            icon: Icon(Icons.menu, color: sigo.focusHeader),
            tooltip: hasDrawer
                ? 'Abrir menu'
                : (isSidebarCollapsed ? 'Expandir menu' : 'Recolher menu'),
            onPressed: handleMenuPressed,
          ),
          if (hasBack)
            IconButton(
              key: const Key('sigo-back-button'),
              icon: Icon(Icons.arrow_back, color: sigo.focusHeader),
              tooltip: 'Voltar',
              onPressed: () => _pop(context),
            ),
        ],
      ),
      title: cId != null && switcherScopeId != null
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        if (hasBack && !isNarrow)
                          TextSpan(
                            text: 'Voltar • ',
                            style: TextStyle(
                              color: sigo.focusHeader.withValues(alpha: 0.8),
                              fontSize: 14,
                            ),
                          ),
                        TextSpan(
                          text: title,
                          style: TextStyle(
                            color: sigo.focusHeader,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  flex: 2,
                  child: LoteamentoSwitcher(
                    construtoraId: cId,
                    currentLoteamentoId: switcherScopeId,
                    isObraContext: isObraContext,
                  ),
                ),
              ],
            )
          : Text.rich(
              TextSpan(
                children: [
                  if (hasBack)
                    TextSpan(
                      text: 'Voltar • ',
                      style: TextStyle(
                        color: sigo.focusHeader.withValues(alpha: 0.8),
                        fontSize: 14,
                      ),
                    ),
                  TextSpan(
                    text: title,
                    style: TextStyle(
                      color: sigo.focusHeader,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
      actions: [
        ...?actions,
        SyncIndicator(construtoraId: cId, obraId: oId, compact: isNarrow),
        const SizedBox(width: 6),
        SigoThemeToggleButton(onDarkHeader: true, compact: isCompact),
        const SizedBox(width: 6),
        const NotificationsButton(),
        SizedBox(width: isNarrow ? 4 : 8),
        PopupMenuButton<_SigoAvatarMenuAction>(
          key: const Key('sigo-avatar-menu'),
          tooltip: 'Conta',
          enabled: user != null,
          onSelected: (value) {
            if (value == _SigoAvatarMenuAction.changePassword) {
              showDialog<void>(
                context: context,
                barrierDismissible: false,
                builder: (_) => const _ChangePasswordDialog(),
              );
            }
          },
          itemBuilder: (ctx) => [
            if (email.isNotEmpty) ...[
              PopupMenuItem<_SigoAvatarMenuAction>(
                enabled: false,
                child: Text(
                  email,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const PopupMenuDivider(),
            ],
            const PopupMenuItem<_SigoAvatarMenuAction>(
              value: _SigoAvatarMenuAction.changePassword,
              child: Row(
                children: [
                  Icon(Icons.lock_reset, size: 18),
                  SizedBox(width: 8),
                  Flexible(child: Text('Alterar senha')),
                ],
              ),
            ),
          ],
          child: CircleAvatar(
            radius: isNarrow ? 16 : 20,
            backgroundColor: sigo.focusSidebar.withValues(alpha: 0.22),
            child: Text(
              initial,
              style: TextStyle(
                color: sigo.focusSidebar,
                fontWeight: FontWeight.bold,
                fontSize: isNarrow ? 13 : 14,
              ),
            ),
          ),
        ),
        SizedBox(width: isNarrow ? 8 : 16),
      ],
    );
  }
}

class LoteamentoSwitcher extends ConsumerWidget {
  final String construtoraId;
  final String currentLoteamentoId;
  final bool isObraContext;

  const LoteamentoSwitcher({
    super.key,
    required this.construtoraId,
    required this.currentLoteamentoId,
    this.isObraContext = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sigo = context.sigoTheme;
    final loteamentosAsync = ref.watch(
      watchLoteamentosProvider((construtoraId: construtoraId)),
    );
    return loteamentosAsync.maybeWhen(
      data: (loteamentos) {
        if (loteamentos.isEmpty) return const SizedBox.shrink();
        String? selectedValue;
        for (final l in loteamentos) {
          if (l.id == currentLoteamentoId) {
            selectedValue = l.id;
            break;
          }
        }
        selectedValue ??= loteamentos
            .where((l) => l.effectiveObraId == currentLoteamentoId)
            .map((l) => l.id)
            .firstOrNull;

        return Container(
          constraints: const BoxConstraints(maxWidth: 210),
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: sigo.isDark ? sigo.surfaceElevated : sigo.surfaceRaised,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: sigo.borderHairline),
          ),
          child: DropdownButtonHideUnderline(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final showSelectedIcon = constraints.maxWidth >= 90;
                return DropdownButton<String>(
                  key: const Key('loteamento-switcher-dropdown'),
                  isExpanded: true,
                  dropdownColor: sigo.surfaceRaised,
                  value: selectedValue,
                  hint: Text(
                    'Selecionar Loteamento',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: sigo.inkDisabled),
                  ),
                  icon: Icon(Icons.swap_horiz, size: 18, color: sigo.brandGold),
                  style: TextStyle(
                    color: sigo.inkPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  selectedItemBuilder: showSelectedIcon
                      ? null
                      : (_) => loteamentos.map((l) {
                          return Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              l.name,
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          );
                        }).toList(),
                  items: loteamentos.map((l) {
                    return DropdownMenuItem<String>(
                      key: Key('loteamento-switcher-item-${l.id}'),
                      value: l.id,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.business,
                            size: 14,
                            color: l.id == selectedValue
                                ? sigo.actionBlue
                                : sigo.inkDisabled,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              l.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (newLoteamentoId) {
                    if (newLoteamentoId != null &&
                        newLoteamentoId != selectedValue) {
                      if (isObraContext) {
                        final target = loteamentos
                            .where((l) => l.id == newLoteamentoId)
                            .firstOrNull;
                        final targetObraId =
                            target?.effectiveObraId ?? newLoteamentoId;
                        context.go(
                          '/construtoras/$construtoraId/obra/$targetObraId',
                        );
                      } else {
                        context.go(
                          '/construtoras/$construtoraId/loteamentos/$newLoteamentoId',
                        );
                      }
                    }
                  },
                );
              },
            ),
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

class _ChangePasswordDialog extends ConsumerStatefulWidget {
  const _ChangePasswordDialog();

  @override
  ConsumerState<_ChangePasswordDialog> createState() =>
      _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends ConsumerState<_ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _currentPassCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  bool _isSaving = false;
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  String? _errorMessage;

  @override
  void dispose() {
    _currentPassCtrl.dispose();
    _newPassCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_formKey.currentState?.validate() != true) return;
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      await ref
          .read(authRepositoryProvider)
          .changePassword(
            currentPassword: _currentPassCtrl.text,
            newPassword: _newPassCtrl.text,
          );
      if (mounted) {
        final sigo = context.sigoTheme;
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: sigo.lotOnTimeInk,
            content: Text(
              'Senha alterada com sucesso!',
              style: TextStyle(
                color: sigo.onAccent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        final msg = e.toString().startsWith('Exception: ')
            ? e.toString().substring(11)
            : e.toString();
        setState(() => _errorMessage = msg);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sigo = context.sigoTheme;
    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.lock_reset, color: sigo.actionBlue),
          const SizedBox(width: 8),
          const Text('Alterar Senha'),
        ],
      ),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const Key('change-password-current'),
                  controller: _currentPassCtrl,
                  obscureText: _obscureCurrent,
                  decoration: InputDecoration(
                    labelText: 'Senha atual',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureCurrent
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () =>
                          setState(() => _obscureCurrent = !_obscureCurrent),
                    ),
                  ),
                  validator: (val) {
                    if (val == null || val.isEmpty) {
                      return 'Informe sua senha atual.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('change-password-new'),
                  controller: _newPassCtrl,
                  obscureText: _obscureNew,
                  decoration: InputDecoration(
                    labelText: 'Nova senha',
                    helperText: 'Mínimo de 8 caracteres.',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureNew
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () =>
                          setState(() => _obscureNew = !_obscureNew),
                    ),
                  ),
                  validator: (val) {
                    if (val == null || val.length < 8) {
                      return 'A nova senha deve ter no mínimo 8 caracteres.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('change-password-confirm'),
                  controller: _confirmPassCtrl,
                  obscureText: _obscureConfirm,
                  decoration: InputDecoration(
                    labelText: 'Confirmar nova senha',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureConfirm
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () =>
                          setState(() => _obscureConfirm = !_obscureConfirm),
                    ),
                  ),
                  validator: (val) {
                    if (val != _newPassCtrl.text) {
                      return 'As senhas não coincidem.';
                    }
                    return null;
                  },
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _errorMessage!,
                    style: TextStyle(
                      color: sigo.danger,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          key: const Key('change-password-submit'),
          onPressed: _isSaving ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: sigo.actionBlue,
            foregroundColor: sigo.onAccent,
          ),
          child: _isSaving
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: sigo.onAccent,
                  ),
                )
              : const Text('Salvar Nova Senha'),
        ),
      ],
    );
  }
}
