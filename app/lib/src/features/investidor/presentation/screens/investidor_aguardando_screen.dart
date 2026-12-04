import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../authentication/data/auth_repository.dart';
import '../../application/investidor_providers.dart';
import '../../domain/investidor_models.dart';

/// Tela de espera/bloqueio exibida ao investidor antes da aprovação cadastral.
class InvestidorAguardandoScreen extends ConsumerWidget {
  const InvestidorAguardandoScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentInvestidorProfileProvider);

    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Card(
                elevation: 2,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: profileAsync.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (error, _) => Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 48,
                          color: Colors.redAccent,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Erro ao carregar seu cadastro',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          error.toString(),
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey[700]),
                        ),
                        const SizedBox(height: 24),
                        _AguardandoActions(ref: ref),
                      ],
                    ),
                    data: (profile) => _AguardandoContent(
                      profile: profile,
                      ref: ref,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AguardandoContent extends StatelessWidget {
  final InvestidorProfile? profile;
  final WidgetRef ref;

  const _AguardandoContent({required this.profile, required this.ref});

  @override
  Widget build(BuildContext context) {
    final isBloqueado = profile?.statusAprovacao == StatusAprovacao.bloqueado;
    final statusIcon = isBloqueado
        ? Icons.block_outlined
        : Icons.hourglass_top_rounded;
    final statusColor = isBloqueado ? Colors.red[700]! : Colors.orange[700]!;
    final statusTitle = isBloqueado
        ? 'Acesso bloqueado — entre em contato com a administração'
        : 'Cadastro em análise — sua conta aguarda aprovação da construtora';

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CircleAvatar(
          radius: 32,
          backgroundColor: statusColor.withValues(alpha: 0.12),
          child: Icon(statusIcon, size: 36, color: statusColor),
        ),
        const SizedBox(height: 16),
        Text(
          statusTitle,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          isBloqueado
              ? 'Seu perfil encontra-se bloqueado no Portal do Investidor.'
              : 'Assim que a construtora aprovar seu cadastro, você terá acesso completo aos seus aportes.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: Colors.grey[600]),
        ),
        if (profile != null) ...[
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[200]!),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (profile!.nome.isNotEmpty)
                  _InfoRow(label: 'Nome', value: profile!.nome),
                if (profile!.email.isNotEmpty)
                  _InfoRow(label: 'E-mail', value: profile!.email),
                if (profile!.cpf.isNotEmpty)
                  _InfoRow(label: 'CPF', value: profile!.cpf),
                if (profile!.construtoraId.isNotEmpty)
                  _InfoRow(
                    label: 'Construtora',
                    value: profile!.construtoraId,
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 24),
        _AguardandoActions(ref: ref),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              '$label:',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: Colors.grey[700],
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _AguardandoActions extends StatelessWidget {
  final WidgetRef ref;

  const _AguardandoActions({required this.ref});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 46,
          child: ElevatedButton.icon(
            key: const Key('aguardando-verificar-button'),
            onPressed: () => ref.invalidate(currentInvestidorProfileProvider),
            icon: const Icon(Icons.refresh),
            label: const Text('Verificar aprovação'),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 44,
          child: OutlinedButton.icon(
            key: const Key('aguardando-sair-button'),
            onPressed: () => ref.read(authRepositoryProvider).signOut(),
            icon: const Icon(Icons.logout),
            label: const Text('Sair'),
          ),
        ),
      ],
    );
  }
}
