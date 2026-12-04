import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../common_widgets/sigo_layout.dart';
import '../../../design_system/sigo_theme.dart';
import 'financeiro_provider.dart';
import '../domain/despesa.dart';
import '../data/financeiro_repository.dart';

class FinanceiroListScreen extends ConsumerWidget {
  final String construtoraId;

  const FinanceiroListScreen({super.key, required this.construtoraId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sigo = context.sigoTheme;
    final despesasAsync = ref.watch(despesasConstrutoraProvider(construtoraId));

    return SigoLayout(
      title: 'Contas a Pagar / Financeiro',
      activeRoute: '/construtoras/$construtoraId/financeiro',
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: sigo.actionBlue,
        foregroundColor: sigo.onAccent,
        onPressed: () =>
            context.go('/construtoras/$construtoraId/financeiro/novo'),
        icon: const Icon(Icons.add),
        label: const Text('Nova Despesa'),
      ),
      child: despesasAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Erro: $e')),
        data: (despesas) {
          int totalPendente = 0;
          int totalPago = 0;
          for (var d in despesas) {
            if (d.status == StatusDespesa.pago) {
              totalPago += d.valorEmCentavos;
            } else {
              totalPendente += d.valorEmCentavos;
            }
          }

          return Column(
            children: [
              // Resumo
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Expanded(
                      child: Card(
                        color: sigo.lotDelayedBg,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: sigo.lotDelayedInk.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            children: [
                              Text(
                                'A Pagar / Atrasado',
                                style: TextStyle(
                                  color: sigo.inkSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'R\$ ${(totalPendente / 100).toStringAsFixed(2)}',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: sigo.lotDelayedInk,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Card(
                        color: sigo.lotOnTimeBg,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: sigo.lotOnTimeInk.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            children: [
                              Text(
                                'Total Pago',
                                style: TextStyle(
                                  color: sigo.inkSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'R\$ ${(totalPago / 100).toStringAsFixed(2)}',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: sigo.lotOnTimeInk,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: despesas.length,
                  itemBuilder: (context, index) {
                    final d = despesas[index];
                    final isPago = d.status == StatusDespesa.pago;
                    final isAtrasado =
                        !isPago && d.dataVencimento.isBefore(DateTime.now());

                    final (statusBg, statusInk) = isPago
                        ? (sigo.lotOnTimeBg, sigo.lotOnTimeInk)
                        : isAtrasado
                        ? (sigo.lotDelayedBg, sigo.lotDelayedInk)
                        : (sigo.lotPausedBg, sigo.lotPausedInk);

                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: statusBg,
                          child: Icon(
                            isPago ? Icons.check : Icons.money_off,
                            color: statusInk,
                          ),
                        ),
                        title: Text(
                          d.descricao,
                          style: TextStyle(
                            color: sigo.inkPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          'Valor: R\$ ${d.valor.toStringAsFixed(2)}\nVencimento: ${d.dataVencimento.day.toString().padLeft(2, '0')}/${d.dataVencimento.month.toString().padLeft(2, '0')}/${d.dataVencimento.year}\nCategoria: ${d.categoria}',
                          style: TextStyle(
                            color: sigo.inkSecondary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        isThreeLine: true,
                        trailing: isPago
                            ? null
                            : IconButton(
                                icon: Icon(
                                  Icons.check_circle_outline,
                                  color: sigo.lotOnTimeInk,
                                ),
                                onPressed: () async {
                                  try {
                                    await ref
                                        .read(financeiroRepositoryProvider)
                                        .marcarComoPago(construtoraId, d.id);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Pagamento salvo localmente; aguardando confirmação do servidor.',
                                              ),
                                            ),
                                          );
                                    }
                                  } catch (e) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Não foi possível salvar: $e',
                                              ),
                                            ),
                                          );
                                    }
                                  }
                                },
                                tooltip: 'Dar Baixa',
                              ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
