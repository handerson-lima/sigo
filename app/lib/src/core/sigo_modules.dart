import 'package:flutter/material.dart';

import 'contracts.dart';

/// Escopo em que um módulo do SIGO atua.
enum SigoModuleScope { organizacao, obra, ambos }

/// Agrupamento visual dos módulos na tela de Permissões.
enum SigoModuleCategory {
  operacoes('Operações & Canteiro', Icons.construction),
  pessoasSeguranca('Pessoas & Segurança', Icons.health_and_safety_outlined),
  financeiroSuprimentos(
    'Financeiro & Suprimentos',
    Icons.account_balance_wallet_outlined,
  ),
  investidores('Investidores', Icons.trending_up);

  final String label;
  final IconData icon;

  const SigoModuleCategory(this.label, this.icon);
}

/// Definição canônica de um módulo/feature delegável no SIGO.
@immutable
class SigoModuleDefinition {
  final String key;
  final String label;
  final String shortLabel;
  final String description;
  final IconData icon;
  final SigoModuleCategory category;
  final SigoModuleScope scope;

  const SigoModuleDefinition({
    required this.key,
    required this.label,
    required this.shortLabel,
    required this.description,
    required this.icon,
    required this.category,
    required this.scope,
  });

  bool get supportsOrganizacao =>
      scope == SigoModuleScope.organizacao || scope == SigoModuleScope.ambos;

  bool get supportsObra =>
      scope == SigoModuleScope.obra || scope == SigoModuleScope.ambos;
}

/// Catálogo canônico único de todos os módulos do SIGO.
///
/// Módulos administrativos exclusivos (Membros, Permissões, Painel Dev) não
/// fazem parte deste catálogo e permanecem restritos a Admin/Owner/Dev.
const List<SigoModuleDefinition> sigoAllModules = [
  SigoModuleDefinition(
    key: 'lotes',
    label: 'Loteamentos & Estrutura',
    shortLabel: 'Lotes',
    description: 'Visualizar e navegar loteamentos, quadras, lotes e etapas.',
    icon: Icons.map,
    category: SigoModuleCategory.operacoes,
    scope: SigoModuleScope.ambos,
  ),
  SigoModuleDefinition(
    key: 'diario',
    label: 'Diário de Loteamento (RDO)',
    shortLabel: 'Diário',
    description: 'Lançar e consultar diários de obra e ocorrências.',
    icon: Icons.assignment,
    category: SigoModuleCategory.operacoes,
    scope: SigoModuleScope.obra,
  ),
  SigoModuleDefinition(
    key: 'validacao',
    label: 'Validação & Qualidade',
    shortLabel: 'Validação',
    description: 'Templates de checklist e vistorias de qualidade nos lotes.',
    icon: Icons.rule,
    category: SigoModuleCategory.operacoes,
    scope: SigoModuleScope.ambos,
  ),
  SigoModuleDefinition(
    key: 'rh',
    label: 'Recursos Humanos & Chamada',
    shortLabel: 'RH',
    description: 'Cadastro de funcionários, equipes e chamada diária na obra.',
    icon: Icons.people,
    category: SigoModuleCategory.pessoasSeguranca,
    scope: SigoModuleScope.ambos,
  ),
  SigoModuleDefinition(
    key: 'epi',
    label: 'EPIs (Catálogo & Entregas)',
    shortLabel: 'EPIs',
    description: 'Catálogo central de EPIs, entregas e termos assinados.',
    icon: Icons.health_and_safety,
    category: SigoModuleCategory.pessoasSeguranca,
    scope: SigoModuleScope.ambos,
  ),
  SigoModuleDefinition(
    key: 'estoque',
    label: 'Almoxarifado & Estoque',
    shortLabel: 'Estoque',
    description: 'Materiais, movimentações e apropriação de estoque na obra.',
    icon: Icons.inventory_2,
    category: SigoModuleCategory.financeiroSuprimentos,
    scope: SigoModuleScope.ambos,
  ),
  SigoModuleDefinition(
    key: 'fornecedores',
    label: 'Fornecedores',
    shortLabel: 'Fornecedores',
    description: 'Cadastro e consulta de fornecedores da construtora.',
    icon: Icons.storefront_outlined,
    category: SigoModuleCategory.financeiroSuprimentos,
    scope: SigoModuleScope.organizacao,
  ),
  SigoModuleDefinition(
    key: 'compras',
    label: 'Compras e NF',
    shortLabel: 'Compras',
    description: 'Pedidos de compra, notas fiscais e parcelas da obra.',
    icon: Icons.shopping_cart_outlined,
    category: SigoModuleCategory.financeiroSuprimentos,
    scope: SigoModuleScope.obra,
  ),
  SigoModuleDefinition(
    key: 'adm',
    label: 'Contas a Pagar / ADM',
    shortLabel: 'ADM',
    description: 'Despesas administrativas e contas a pagar por loteamento.',
    icon: Icons.receipt_long,
    category: SigoModuleCategory.financeiroSuprimentos,
    scope: SigoModuleScope.obra,
  ),
  SigoModuleDefinition(
    key: 'custos_360',
    label: 'Visão 360 Custos',
    shortLabel: 'Custos 360',
    description: 'Consolidado de custos por obra e detalhamento por lote.',
    icon: Icons.query_stats_rounded,
    category: SigoModuleCategory.financeiroSuprimentos,
    scope: SigoModuleScope.obra,
  ),
  SigoModuleDefinition(
    key: 'financeiro',
    label: 'Financeiro Corporativo',
    shortLabel: 'Financeiro',
    description: 'Despesas gerais da construtora e baixa de pagamentos.',
    icon: Icons.account_balance_wallet,
    category: SigoModuleCategory.financeiroSuprimentos,
    scope: SigoModuleScope.organizacao,
  ),
  SigoModuleDefinition(
    key: 'investidores',
    label: 'Portal de Investidores (Gestão)',
    shortLabel: 'Investidores',
    description: 'Cadastro e aprovação de investidores, aportes e marcos.',
    icon: Icons.account_balance_wallet_outlined,
    category: SigoModuleCategory.investidores,
    scope: SigoModuleScope.organizacao,
  ),
];

/// Todos os módulos configuráveis no nível da Organização (inclui módulos de obra
/// para herança automática em todos os loteamentos vinculados).
List<SigoModuleDefinition> get sigoOrgModules => sigoAllModules;

/// Módulos aplicáveis especificamente a cada obra/loteamento.
List<SigoModuleDefinition> get sigoObraModules =>
    sigoAllModules.where((m) => m.supportsObra).toList(growable: false);

final List<String> sigoOrgModuleKeys = List<String>.unmodifiable(
  sigoOrgModules.map((m) => m.key),
);

final List<String> sigoObraModuleKeys = List<String>.unmodifiable(
  sigoObraModules.map((m) => m.key),
);

final Map<String, SigoModuleDefinition> _modulesByKey = {
  for (final m in sigoAllModules) m.key: m,
};

SigoModuleDefinition? sigoModuleByKey(String key) =>
    _modulesByKey[normalizeModule(key)];

/// Perfis rápidos (presets) para atribuição em 1 clique na tela de Permissões.
@immutable
class SigoPermissionPreset {
  final String id;
  final String label;
  final String description;
  final IconData icon;
  final List<String> orgModules;
  final List<String> obraModules;

  const SigoPermissionPreset({
    required this.id,
    required this.label,
    required this.description,
    required this.icon,
    required this.orgModules,
    required this.obraModules,
  });
}

const List<SigoPermissionPreset> sigoPermissionPresets = [
  SigoPermissionPreset(
    id: 'engenheiro_obra',
    label: 'Engenheiro de Obra',
    description: 'Lotes, diário, validação e EPIs.',
    icon: Icons.engineering_outlined,
    orgModules: ['lotes', 'validacao', 'diario', 'epi'],
    obraModules: ['lotes', 'diario', 'validacao', 'epi'],
  ),
  SigoPermissionPreset(
    id: 'mestre_apontador',
    label: 'Mestre / Apontador',
    description: 'Diário, chamada RH, EPIs e validação no canteiro.',
    icon: Icons.assignment_ind_outlined,
    orgModules: [],
    obraModules: ['diario', 'rh', 'epi', 'validacao'],
  ),
  SigoPermissionPreset(
    id: 'almoxarife',
    label: 'Almoxarife',
    description: 'Almoxarifado central, fornecedores e compras.',
    icon: Icons.inventory_2_outlined,
    orgModules: ['estoque', 'fornecedores'],
    obraModules: ['estoque', 'compras'],
  ),
  SigoPermissionPreset(
    id: 'analista_rh',
    label: 'Analista de RH',
    description: 'RH, equipes, chamada diária e EPIs.',
    icon: Icons.badge_outlined,
    orgModules: ['rh', 'epi'],
    obraModules: ['rh', 'epi'],
  ),
  SigoPermissionPreset(
    id: 'financeiro_adm',
    label: 'Financeiro / ADM',
    description: 'Financeiro, fornecedores, ADM, compras e custos 360.',
    icon: Icons.payments_outlined,
    orgModules: ['financeiro', 'fornecedores'],
    obraModules: ['adm', 'compras', 'custos_360'],
  ),
  SigoPermissionPreset(
    id: 'gestor_investidores',
    label: 'Gestor de Investidores',
    description: 'Gestão de investidores e visualização de lotes.',
    icon: Icons.trending_up,
    orgModules: ['investidores', 'lotes'],
    obraModules: ['lotes'],
  ),
];
