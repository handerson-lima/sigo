import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/contracts.dart';
import '../../authentication/data/user_repository.dart';
import 'current_permissions_provider.dart';
import 'access_denied_screen.dart';

import '../../../common_widgets/sigo_layout.dart';
import '../../../common_widgets/sigo_module_card.dart';
import '../../../design_system/sigo_theme.dart';
import '../../validacao/routing/validacao_routes.dart';

class ObraDashboardScreen extends ConsumerWidget {
  final String construtoraId;
  final String obraId;

  const ObraDashboardScreen({
    super.key,
    required this.construtoraId,
    required this.obraId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sigo = context.sigoTheme;
    final isDev = ref.watch(trustedDevProvider).value == true;
    final permissionsAsync = ref.watch(
      currentPermissionsProvider((
        construtoraId: construtoraId,
        obraId: obraId,
      )),
    );
    final activeMember = permissionsAsync.asData?.value;
    final centralMember = ref
        .watch(construtoraPermissionProvider(construtoraId))
        .value;
    final canCentralLotes = SigoPermissionResolver.hasOrgModule(
      isDev: isDev,
      cm: centralMember,
      module: 'lotes',
    );
    final canObraLotes =
        canCentralLotes ||
        (activeMember != null &&
            activeMember.isActive &&
            (activeMember.isAdmin ||
                activeMember.modules.map(normalizeModule).contains('lotes'))) ||
        SigoPermissionResolver.hasObraModule(
          isDev: isDev,
          cm: centralMember,
          obra: activeMember,
          module: 'lotes',
        );
    final canDiario =
        (activeMember != null &&
            activeMember.isActive &&
            (activeMember.isAdmin ||
                activeMember.modules
                    .map(normalizeModule)
                    .contains('diario'))) ||
        SigoPermissionResolver.hasObraModule(
          isDev: isDev,
          cm: centralMember,
          obra: activeMember,
          module: 'diario',
        );
    final canValidacao =
        (activeMember != null &&
            activeMember.isActive &&
            (activeMember.isAdmin ||
                activeMember.modules
                    .map(normalizeModule)
                    .contains('validacao'))) ||
        SigoPermissionResolver.hasObraModule(
          isDev: isDev,
          cm: centralMember,
          obra: activeMember,
          module: 'validacao',
        );
    final canRh =
        (activeMember != null &&
            activeMember.isActive &&
            (activeMember.isAdmin ||
                activeMember.modules.map(normalizeModule).contains('rh'))) ||
        SigoPermissionResolver.hasObraModule(
          isDev: isDev,
          cm: centralMember,
          obra: activeMember,
          module: 'rh',
        );
    final canEpi =
        (activeMember != null &&
            activeMember.isActive &&
            (activeMember.isAdmin ||
                activeMember.modules.map(normalizeModule).contains('epi'))) ||
        SigoPermissionResolver.hasObraModule(
          isDev: isDev,
          cm: centralMember,
          obra: activeMember,
          module: 'epi',
        );
    final canAdm =
        (activeMember != null &&
            activeMember.isActive &&
            (activeMember.isAdmin ||
                activeMember.modules.map(normalizeModule).contains('adm'))) ||
        SigoPermissionResolver.hasObraModule(
          isDev: isDev,
          cm: centralMember,
          obra: activeMember,
          module: 'adm',
        );
    final canCompras =
        (activeMember != null &&
            activeMember.isActive &&
            (activeMember.isAdmin ||
                activeMember.modules
                    .map(normalizeModule)
                    .contains('compras'))) ||
        SigoPermissionResolver.hasObraModule(
          isDev: isDev,
          cm: centralMember,
          obra: activeMember,
          module: 'compras',
        );
    final canCustos360 =
        (activeMember != null &&
            activeMember.isActive &&
            (activeMember.isAdmin ||
                activeMember.modules
                    .map(normalizeModule)
                    .contains('custos_360'))) ||
        SigoPermissionResolver.hasObraModule(
          isDev: isDev,
          cm: centralMember,
          obra: activeMember,
          module: 'custos_360',
        );
    final canEstoque =
        SigoPermissionResolver.hasOrgModule(
          isDev: isDev,
          cm: centralMember,
          module: 'estoque',
        ) ||
        (activeMember != null &&
            activeMember.isActive &&
            (activeMember.isAdmin ||
                activeMember.modules
                    .map(normalizeModule)
                    .contains('estoque'))) ||
        SigoPermissionResolver.hasObraModule(
          isDev: isDev,
          cm: centralMember,
          obra: activeMember,
          module: 'estoque',
        );
    final canFinanceiro = SigoPermissionResolver.hasOrgModule(
      isDev: isDev,
      cm: centralMember,
      module: 'financeiro',
    );

    final showCanteiro = canObraLotes || canDiario || canValidacao;
    final showPessoas = canRh || canEpi;
    final showGestao =
        canAdm || canCompras || canCustos360 || canEstoque || canFinanceiro;

    return permissionsAsync.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (err, stack) =>
          Scaffold(body: Center(child: Text('Erro de validação: $err'))),
      data: (member) {
        if (member == null || !member.isActive) {
          return const AccessDeniedScreen();
        }

        return SigoLayout(
          title: 'Painel do Loteamento',
          activeRoute: '/construtoras/$construtoraId/obra/$obraId',
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bem-vindo ao Painel',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: sigo.inkPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  elevation: sigo.isDark ? 0 : 2,
                  color: sigo.surfaceRaised,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: sigo.borderHairline),
                  ),
                  child: ListTile(
                    leading: Icon(
                      member.isAdmin
                          ? Icons.admin_panel_settings
                          : Icons.person,
                      color: member.isAdmin ? sigo.brandGold : sigo.actionBlue,
                      size: 32,
                    ),
                    title: Text(
                      member.isAdmin ? 'Nível: Administrador' : 'Nível: Membro',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: sigo.inkPrimary,
                      ),
                    ),
                    subtitle: Text(
                      'ID do Loteamento: $obraId',
                      style: TextStyle(color: sigo.inkSecondary),
                    ),
                  ),
                ),
                const SizedBox(height: 28),

                if (showCanteiro) ...[
                  // Categoria 1: Canteiro & Produção
                  const _CategoryHeader(
                    icon: Icons.construction,
                    title: 'Canteiro & Produção',
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 20,
                    runSpacing: 20,
                    children: [
                      if (canObraLotes)
                        SigoModuleCard(
                          icon: Icons.map,
                          title: 'Loteamentos',
                          onTap: () => context.go(
                            '/construtoras/$construtoraId/loteamentos',
                          ),
                        ),
                      if (canDiario)
                        SigoModuleCard(
                          icon: Icons.assignment,
                          title: 'Diário de Loteamento',
                          onTap: () => context.go(
                            '/construtoras/$construtoraId/obra/$obraId/diarios',
                          ),
                        ),
                      if (canValidacao)
                        SigoModuleCard(
                          icon: Icons.rule,
                          title: 'Validação & Qualidade',
                          onTap: () => context.go(
                            ValidacaoPaths.obraValidacoesFor(
                              construtoraId,
                              obraId,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],

                if (showPessoas) ...[
                  // Categoria 2: Pessoas & Segurança
                  const _CategoryHeader(
                    icon: Icons.health_and_safety_outlined,
                    title: 'Pessoas & Segurança',
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 20,
                    runSpacing: 20,
                    children: [
                      if (canRh)
                        SigoModuleCard(
                          icon: Icons.playlist_add_check,
                          title: 'Chamada Diária (RH)',
                          onTap: () => context.go(
                            '/construtoras/$construtoraId/obra/$obraId/rh/chamadas',
                          ),
                        ),
                      if (canEpi)
                        SigoModuleCard(
                          icon: Icons.health_and_safety,
                          title: 'Entrega de EPIs',
                          onTap: () => context.go(
                            '/construtoras/$construtoraId/obra/$obraId/epis/entrega',
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],

                if (showGestao) ...[
                  // Categoria 3: Gestão & Suprimentos
                  const _CategoryHeader(
                    icon: Icons.account_balance,
                    title: 'Gestão & Suprimentos',
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 20,
                    runSpacing: 20,
                    children: [
                      if (canAdm)
                        SigoModuleCard(
                          icon: Icons.receipt_long,
                          title: 'Contas a Pagar / ADM',
                          onTap: () => context.go(
                            '/construtoras/$construtoraId/obra/$obraId/despesas',
                          ),
                        ),
                      if (canCompras)
                        SigoModuleCard(
                          icon: Icons.shopping_cart_outlined,
                          title: 'Compras e NF',
                          onTap: () => context.go(
                            '/construtoras/$construtoraId/obra/$obraId/compras',
                          ),
                        ),
                      if (canCustos360)
                        SigoModuleCard(
                          icon: Icons.query_stats_rounded,
                          title: 'Visão 360 Custos',
                          onTap: () => context.go(
                            '/construtoras/$construtoraId/obra/$obraId/custos-360',
                          ),
                        ),
                      if (canEstoque)
                        SigoModuleCard(
                          icon: Icons.inventory_2,
                          title: 'Almoxarifado',
                          onTap: () => context.go(
                            '/construtoras/$construtoraId/almoxarifado',
                          ),
                        ),
                      if (canFinanceiro)
                        SigoModuleCard(
                          icon: Icons.account_balance_wallet,
                          title: 'Financeiro',
                          onTap: () => context.go(
                            '/construtoras/$construtoraId/financeiro',
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CategoryHeader extends StatelessWidget {
  final IconData icon;
  final String title;

  const _CategoryHeader({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    final sigo = context.sigoTheme;
    return Row(
      children: [
        Icon(icon, size: 20, color: sigo.inkSecondary),
        const SizedBox(width: 8),
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: sigo.inkPrimary,
          ),
        ),
      ],
    );
  }
}
