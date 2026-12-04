import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/sigo_theme.dart';
import '../data/loteamentos_import_repository.dart';

final draftStreamProvider = StreamProvider.family<Map<String, dynamic>?, String>((ref, draftId) {
  final repo = ref.watch(loteamentosImportRepositoryProvider);
  return repo.watchDraft(draftId);
});

class LoteamentoProcessingScreen extends ConsumerStatefulWidget {
  final String construtoraId;
  final String draftId;

  const LoteamentoProcessingScreen({
    super.key,
    required this.construtoraId,
    required this.draftId,
  });

  @override
  ConsumerState<LoteamentoProcessingScreen> createState() => _LoteamentoProcessingScreenState();
}

class _LoteamentoProcessingScreenState extends ConsumerState<LoteamentoProcessingScreen> {
  @override
  Widget build(BuildContext context) {
    final sigo = context.sigoTheme;
    final draftStream = ref.watch(draftStreamProvider(widget.draftId));

    return Scaffold(
      body: Center(
        child: draftStream.when(
          data: (data) {
            if (data == null) {
              // Ainda não existe (processando background)
              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 24),
                  Text(
                    'Processando Importação...',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: sigo.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Aguarde enquanto o servidor extrai os dados cadastrais dos arquivos. Não feche esta tela.',
                    style: TextStyle(color: sigo.inkSecondary),
                  ),
                ],
              );
            }

            if (data['status'] == 'erro') {
              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error, color: sigo.danger, size: 64),
                  const SizedBox(height: 16),
                  Text(
                    'Não foi possível extrair os dados do arquivo:\n${data['processingError'] ?? 'erro desconhecido'}',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: sigo.inkPrimary),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: sigo.actionBlue,
                      foregroundColor: sigo.onAccent,
                    ),
                    onPressed: () => context.pop(),
                    child: const Text('Voltar'),
                  ),
                ],
              );
            }

            // Quando houver data, redireciona automaticamente
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                // Para o futuro canvas de revisão (Epic 3)
                context.replace('/construtoras/${widget.construtoraId}/loteamentos/draft/${widget.draftId}');
              }
            });

            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle, color: sigo.lotOnTimeInk, size: 64),
                const SizedBox(height: 16),
                Text(
                  'Rascunho gerado com sucesso! Redirecionando...',
                  style: TextStyle(color: sigo.inkPrimary),
                ),
              ],
            );
          },
          loading: () => const CircularProgressIndicator(),
          error: (err, stack) => Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error, color: sigo.danger, size: 64),
              const SizedBox(height: 16),
              Text(
                'Erro ao escutar processamento:\n$err',
                textAlign: TextAlign.center,
                style: TextStyle(color: sigo.inkPrimary),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: sigo.actionBlue,
                  foregroundColor: sigo.onAccent,
                ),
                onPressed: () => context.pop(),
                child: const Text('Voltar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
