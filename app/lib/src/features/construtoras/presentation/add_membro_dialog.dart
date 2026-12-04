import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design_system/sigo_theme.dart';
import '../../authentication/data/user_repository.dart';
import '../data/membros_repository.dart';

class AddMembroDialog extends ConsumerStatefulWidget {
  final String construtoraId;

  const AddMembroDialog({super.key, required this.construtoraId});

  @override
  ConsumerState<AddMembroDialog> createState() => _AddMembroDialogState();
}

class _AddMembroDialogState extends ConsumerState<AddMembroDialog> {
  final _emailController = TextEditingController();
  final _nameController = TextEditingController();
  String _selectedRole = 'operario';
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) return;

    setState(() => _isLoading = true);

    try {
      final repo = ref.read(membrosRepositoryProvider);
      final isPending = await repo.concederAcesso(
        email,
        _selectedRole,
        widget.construtoraId,
        isOwner: _selectedRole == 'owner',
        displayName: _nameController.text.trim(),
      );

      if (!mounted) return;
      final sigo = context.sigoTheme;
      Navigator.of(context).pop();

      if (isPending) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'O e-mail não possui conta. Solicitação enviada ao suporte para criação de acesso.',
              style: TextStyle(color: sigo.lotPausedInk),
            ),
            backgroundColor: sigo.isDark
                ? sigo.surfaceElevated
                : sigo.lotPausedBg,
            duration: const Duration(seconds: 5),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Acesso concedido com sucesso!')),
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Erro: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final sigo = context.sigoTheme;
    final isDev = ref.watch(trustedDevProvider).value == true;

    return AlertDialog(
      backgroundColor: sigo.surfaceRaised,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: sigo.borderHairline),
      ),
      title: const Text('Adicionar Membro'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(labelText: 'Nome do Funcionário'),
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _emailController,
            decoration: const InputDecoration(
              labelText: 'E-mail do Funcionário',
            ),
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _selectedRole,
            decoration: const InputDecoration(labelText: 'Cargo'),
            items: [
              const DropdownMenuItem(
                value: 'operario',
                child: Text('Operário'),
              ),
              const DropdownMenuItem(
                value: 'admin',
                child: Text('Administrador'),
              ),
              if (isDev)
                const DropdownMenuItem(
                  value: 'owner',
                  child: Text('Proprietário'),
                ),
            ],
            onChanged: (val) {
              if (val != null) setState(() => _selectedRole = val);
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: sigo.actionBlue,
            foregroundColor: sigo.onAccent,
          ),
          onPressed: _isLoading ? null : _salvar,
          child: _isLoading
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: sigo.onAccent,
                  ),
                )
              : const Text('Conceder Acesso'),
        ),
      ],
    );
  }
}
