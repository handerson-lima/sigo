import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../common_widgets/sigo_layout.dart';
import '../../../design_system/sigo_theme.dart';
import '../../authentication/data/auth_repository.dart';
import '../data/despesas_adm_repository.dart';
import '../domain/despesa_adm.dart';
import 'despesa_liquidar_dialog.dart';

class DespesaAdmDetailsScreen extends ConsumerWidget {
  final String construtoraId;
  final String obraId;
  final String despesaId;

  const DespesaAdmDetailsScreen({
    super.key,
    required this.construtoraId,
    required this.obraId,
    required this.despesaId,
  });

  Future<void> _liquidar(
    BuildContext context,
    WidgetRef ref,
    DespesaAdm despesa, {
    int? numeroParcela,
  }) async {
    final user = ref.read(authRepositoryProvider).currentUser;
    final uid = user?.uid ?? 'anon';

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => DespesaLiquidarDialog(
        construtoraId: construtoraId,
        obraId: obraId,
        despesa: despesa,
        numeroParcela: numeroParcela,
        userUid: uid,
      ),
    );

    if (result == true && context.mounted) {
      final sigo = context.sigoTheme;
      ref.invalidate(
        despesaDetailsFutureProvider((
          construtoraId: construtoraId,
          obraId: obraId,
          despesaId: despesaId,
        )),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: sigo.isDark
              ? sigo.surfaceElevated
              : sigo.lotOnTimeBg,
          content: Text(
            'Liquidação concluída com sucesso!',
            style: TextStyle(color: sigo.lotOnTimeInk),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sigo = context.sigoTheme;
    final currency = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final dateFormat = DateFormat('dd/MM/yyyy');

    final despesaAsync = ref.watch(
      despesaDetailsFutureProvider((
        construtoraId: construtoraId,
        obraId: obraId,
        despesaId: despesaId,
      )),
    );

    return SigoLayout(
      title: 'Detalhes da Despesa',
      activeRoute:
          '/construtoras/$construtoraId/obra/$obraId/despesas/$despesaId',
      actions: [
        despesaAsync.maybeWhen(
          data: (despesa) {
            if (despesa == null || despesa.status == StatusDespesaAdm.pago) {
              return const SizedBox();
            }
            return IconButton(
              icon: const Icon(Icons.edit),
              tooltip: 'Editar Despesa',
              onPressed: () {
                context.push(
                  '/construtoras/$construtoraId/obra/$obraId/despesas/$despesaId/editar',
                );
              },
            );
          },
          orElse: () => const SizedBox(),
        ),
      ],
      child: despesaAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Erro: $err')),
        data: (despesa) {
          if (despesa == null) {
            return const Center(child: Text('Despesa não encontrada.'));
          }

          final isPaga = despesa.status == StatusDespesaAdm.pago;
          final isCancelada = despesa.status == StatusDespesaAdm.cancelado;
          final Color statusBg = isPaga
              ? sigo.lotOnTimeBg
              : isCancelada
              ? sigo.surfaceElevated
              : sigo.lotPausedBg;
          final Color statusInk = isPaga
              ? sigo.lotOnTimeInk
              : isCancelada
              ? sigo.inkSecondary
              : sigo.lotPausedInk;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Card
                Card(
                  elevation: sigo.isDark ? 0 : 1,
                  color: sigo.surfaceRaised,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: sigo.borderHairline),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: sigo.surfaceElevated,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: sigo.borderHairline),
                              ),
                              child: Text(
                                despesa.categoria.label,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: sigo.inkSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            Chip(
                              label: Text(
                                despesa.status.label,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: statusInk,
                                ),
                              ),
                              backgroundColor: statusBg,
                              side: BorderSide(
                                color: statusInk.withValues(alpha: 0.35),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          despesa.descricao,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: sigo.inkPrimary,
                          ),
                        ),
                        if (despesa.fornecedorNome != null &&
                            despesa.fornecedorNome!.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Icon(
                                Icons.business,
                                size: 16,
                                color: sigo.inkDisabled,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Fornecedor: ${despesa.fornecedorNome!}',
                                style: TextStyle(color: sigo.inkSecondary),
                              ),
                            ],
                          ),
                        ],
                        if (despesa.loteId != null) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Icon(
                                Icons.home_work,
                                size: 16,
                                color: sigo.lotCompleteInk,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Alocação Direta: Lote ${despesa.loteId!}',
                                style: TextStyle(
                                  color: sigo.lotCompleteInk,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                        Divider(height: 24, color: sigo.borderHairline),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Data de Emissão:',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: sigo.inkSecondary,
                                  ),
                                ),
                                Text(
                                  dateFormat.format(despesa.dataEmissao),
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: sigo.inkPrimary,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  'Vencimento:',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: sigo.inkSecondary,
                                  ),
                                ),
                                Text(
                                  dateFormat.format(despesa.dataVencimento),
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: despesa.isVencida
                                        ? sigo.lotDelayedInk
                                        : sigo.inkPrimary,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Card de Valores
                Card(
                  elevation: sigo.isDark ? 0 : 1,
                  color: sigo.surfaceRaised,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: sigo.borderHairline),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Total do Título',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: sigo.inkSecondary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                currency.format(despesa.valorTotal),
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: sigo.inkPrimary,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Total Pago',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: sigo.inkSecondary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                currency.format(despesa.valorPagoCents / 100.0),
                                style: TextStyle(
                                  fontSize: 18,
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
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Saldo Devedor',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: sigo.inkSecondary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                currency.format(
                                  despesa.saldoDevedorCents / 100.0,
                                ),
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: despesa.saldoDevedorCents > 0
                                      ? sigo.lotDelayedInk
                                      : sigo.inkSecondary,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Se houver cancelamento
                if (despesa.status == StatusDespesaAdm.cancelado) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: sigo.lotDelayedBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: sigo.lotDelayedInk.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Título Cancelado',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: sigo.lotDelayedInk,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Motivo: ${despesa.motivoCancelamento ?? "Não informado"}',
                          style: TextStyle(color: sigo.lotDelayedInk),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Se houver anexo
                if (despesa.comprovanteUrl != null &&
                    despesa.comprovanteUrl!.isNotEmpty) ...[
                  Card(
                    elevation: 0,
                    color: sigo.lotCompleteBg,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: sigo.lotCompleteInk.withValues(alpha: 0.35),
                      ),
                    ),
                    child: ListTile(
                      leading: Icon(
                        Icons.picture_as_pdf,
                        color: sigo.danger,
                      ),
                      title: Text(
                        despesa.comprovanteNome ?? 'Documento Comprobatório',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: sigo.inkPrimary,
                        ),
                      ),
                      subtitle: Text(
                        'Toque para visualizar no navegador',
                        style: TextStyle(color: sigo.inkSecondary),
                      ),
                      trailing: Icon(
                        Icons.open_in_new,
                        color: sigo.lotCompleteInk,
                      ),
                      onTap: () {
                        // Link direto
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Parcelas (se parcelado)
                if (despesa.isParcelado && despesa.parcelas.isNotEmpty) ...[
                  Text(
                    'Desdobramento em Parcelas',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: sigo.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: despesa.parcelas.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final p = despesa.parcelas[index];
                      final isParcelaPaga = p.status == StatusDespesaAdm.pago;

                      return Card(
                        elevation: 0,
                        color: sigo.surfaceRaised,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: sigo.borderHairline),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: isParcelaPaga
                                ? sigo.lotOnTimeBg
                                : sigo.infoBg,
                            child: Text(
                              '${p.numero}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isParcelaPaga
                                    ? sigo.lotOnTimeInk
                                    : sigo.infoInk,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                          title: Text(
                            currency.format(p.valorCents / 100.0),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: sigo.inkPrimary,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          subtitle: Text(
                            'Vencimento: ${dateFormat.format(p.dataVencimento)}',
                            style: TextStyle(
                              color: sigo.inkSecondary,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          trailing: isParcelaPaga
                              ? Chip(
                                  label: Text(
                                    'Pago',
                                    style: TextStyle(
                                      color: sigo.lotOnTimeInk,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  backgroundColor: sigo.lotOnTimeBg,
                                  side: BorderSide(
                                    color: sigo.lotOnTimeInk.withValues(
                                      alpha: 0.35,
                                    ),
                                  ),
                                )
                              : ElevatedButton(
                                  onPressed: () => _liquidar(
                                    context,
                                    ref,
                                    despesa,
                                    numeroParcela: p.numero,
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: sigo.actionBlue,
                                    foregroundColor: sigo.onAccent,
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  child: const Text('Liquidar'),
                                ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                ],

                // Botão de Quitação Total
                if (!isPaga && !isCancelada) ...[
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: () => _liquidar(context, ref, despesa),
                      icon: const Icon(Icons.check_circle),
                      label: Text(
                        'Liquidar Valor Restante (${currency.format(despesa.saldoDevedorCents / 100.0)})',
                        style: const TextStyle(
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: sigo.actionBlue,
                        foregroundColor: sigo.onAccent,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
