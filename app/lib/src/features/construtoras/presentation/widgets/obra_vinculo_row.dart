import 'package:flutter/material.dart';

import '../../../../design_system/sigo_theme.dart';
import '../../../obras/domain/obra.dart';
import '../../../obras/domain/obra_member.dart';
import '../membros_providers.dart';
import 'role_chip.dart';

/// Microcopy congelada do estado vazio (texto estático na 8.3 — sem CTA
/// acionável; o botão Atribuir entra no epic 9).
const String obrasVinculadasVazioLabel =
    'Nenhum loteamento vinculado — Atribuir';

/// Estado vazio do bloco Obras do detalhe (UX-DR3).
class ObraVinculoVazio extends StatelessWidget {
  const ObraVinculoVazio({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sigo = context.sigoTheme;
    return Semantics(
      label: obrasVinculadasVazioLabel,
      excludeSemantics: true,
      child: Text(
        obrasVinculadasVazioLabel,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: sigo.inkSecondary,
        ),
      ),
    );
  }
}

/// Linha do vínculo obra ↔ membro: nome + papel obra + status.
/// Overflow com `Trocar papel` e `Remover da obra` (epic 10) quando
/// [onTrocarPapel] ou [onRemover] forem não-nulos.
class ObraVinculoRow extends StatelessWidget {
  final Obra obra;
  final ObraMember vinculo;

  /// Chamado ao selecionar "Trocar papel" no overflow. Nulo = item oculto.
  final VoidCallback? onTrocarPapel;

  /// Chamado ao selecionar "Remover da obra" no overflow. Nulo = item oculto.
  final VoidCallback? onRemover;

  const ObraVinculoRow({
    super.key,
    required this.obra,
    required this.vinculo,
    this.onTrocarPapel,
    this.onRemover,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sigo = context.sigoTheme;
    final papel = rotuloPapelObra(vinculo);
    final ativo = vinculo.isActive;
    final status = rotuloStatusVinculo(ativo);
    final nome = obra.name.trim().isEmpty ? 'Loteamento ${obra.id}' : obra.name;

    final statusBg = ativo ? sigo.lotOnTimeBg : sigo.surfaceElevated;
    final statusBorder = ativo
        ? sigo.lotOnTimeInk.withValues(alpha: 0.35)
        : sigo.borderHairline;
    final statusInk = ativo ? sigo.lotOnTimeInk : sigo.inkSecondary;
    final statusIcon = ativo
        ? Icons.check_circle_outline
        : Icons.remove_circle_outline;

    final hasMenu = onTrocarPapel != null || onRemover != null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.business, size: 20, color: sigo.actionBlue),
              const SizedBox(width: 8),
              Expanded(
                child: Semantics(
                  label: '$nome, $papel, $status',
                  excludeSemantics: true,
                  child: Text(
                    nome,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: sigo.inkPrimary,
                    ),
                  ),
                ),
              ),
              if (hasMenu)
                SizedBox(
                  width: 48,
                  height: 48,
                  child: PopupMenuButton<_ObraVinculoAction>(
                    key: Key('overflow-${obra.id}'),
                    tooltip: 'Opções de vínculo de $nome',
                    padding: EdgeInsets.zero,
                    icon: Icon(
                      Icons.more_vert,
                      size: 24,
                      color: sigo.inkSecondary,
                    ),
                    onSelected: (action) {
                      if (action == _ObraVinculoAction.trocarPapel) {
                        onTrocarPapel?.call();
                      } else {
                        onRemover?.call();
                      }
                    },
                    itemBuilder: (_) => [
                      if (onTrocarPapel != null)
                        const PopupMenuItem(
                          value: _ObraVinculoAction.trocarPapel,
                          child: Text('Trocar papel'),
                        ),
                      if (onRemover != null)
                        const PopupMenuItem(
                          value: _ObraVinculoAction.remover,
                          child: Text('Remover do loteamento'),
                        ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              RoleChip(
                papel: vinculo.isAdmin
                    ? PapelChip.administrador
                    : PapelChip.operario,
                label: papel,
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: statusBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, size: 14, color: statusInk),
                    const SizedBox(width: 4),
                    Text(
                      status,
                      style: TextStyle(
                        color: statusInk,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

enum _ObraVinculoAction { trocarPapel, remover }
