import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../common_widgets/access_guard.dart';
import '../../obras/presentation/current_permissions_provider.dart';
import '../presentation/lote_validacoes_screen.dart';
import '../presentation/obra_validacoes_screen.dart';
import '../presentation/templates_list_screen.dart';
import '../presentation/validacao_form_screen.dart';

/// Constantes de path para validação.
abstract class ValidacaoPaths {
  static const templates = 'validacao/templates';
  static const obraValidacoes = 'obra/:oId/validacoes';
  static const loteValidacoes = 'obra/:oId/lotes/:loteId/validacoes';
  static const novaValidacao = 'obra/:oId/lotes/:loteId/validacoes/nova';
  static const editarValidacao =
      'obra/:oId/lotes/:loteId/validacoes/:validacaoId';
  static const nestedValidacoes = 'validacoes';
  static const nestedNovaValidacao = 'nova';
  static const nestedEditarValidacao = ':validacaoId';

  static String templatesFor(String cId) =>
      '/construtoras/$cId/validacao/templates';
  static String obraValidacoesFor(String cId, String oId) =>
      '/construtoras/$cId/obra/$oId/validacoes';
  static String loteValidacoesFor(String cId, String oId, String loteId) =>
      '/construtoras/$cId/obra/$oId/lotes/$loteId/validacoes';
  static String novaValidacaoFor(String cId, String oId, String loteId) =>
      '/construtoras/$cId/obra/$oId/lotes/$loteId/validacoes/nova';
  static String editarValidacaoFor(
    String cId,
    String oId,
    String loteId,
    String validacaoId,
  ) => '/construtoras/$cId/obra/$oId/lotes/$loteId/validacoes/$validacaoId';

  static String loteNestedValidacoesFor(
    String cId,
    String loteamentoId,
    String quadraId,
    String loteId,
  ) =>
      '/construtoras/$cId/loteamentos/$loteamentoId/quadras/$quadraId/lotes/$loteId/validacoes';

  static String loteNestedNovaValidacaoFor(
    String cId,
    String loteamentoId,
    String quadraId,
    String loteId,
  ) =>
      '/construtoras/$cId/loteamentos/$loteamentoId/quadras/$quadraId/lotes/$loteId/validacoes/nova';

  static String loteNestedEditarValidacaoFor(
    String cId,
    String loteamentoId,
    String quadraId,
    String loteId,
    String validacaoId,
  ) =>
      '/construtoras/$cId/loteamentos/$loteamentoId/quadras/$quadraId/lotes/$loteId/validacoes/$validacaoId';
}

/// Rotas do módulo de validação (nível construtora e rotas legadas por obra).
List<RouteBase> get validacaoRoutes => [
  GoRoute(
    path: ValidacaoPaths.templates,
    builder: (context, state) {
      final cId = state.pathParameters['cId']!;
      return AccessGuard(
        construtoraId: cId,
        module: 'validacao',
        child: TemplatesListScreen(construtoraId: cId),
      );
    },
  ),
  GoRoute(
    path: ValidacaoPaths.obraValidacoes,
    builder: (context, state) {
      final cId = state.pathParameters['cId']!;
      final oId = state.pathParameters['oId']!;
      return AccessGuard(
        construtoraId: cId,
        obraId: oId,
        module: 'validacao',
        child: ObraValidacoesScreen(construtoraId: cId, obraId: oId),
      );
    },
  ),
  GoRoute(
    path: ValidacaoPaths.loteValidacoes,
    builder: (context, state) {
      final cId = state.pathParameters['cId']!;
      final oId = state.pathParameters['oId']!;
      final loteId = state.pathParameters['loteId']!;
      return AccessGuard(
        construtoraId: cId,
        obraId: oId,
        module: 'validacao',
        child: LoteValidacoesScreen(
          construtoraId: cId,
          obraId: oId,
          loteId: loteId,
        ),
      );
    },
  ),
  GoRoute(
    path: ValidacaoPaths.novaValidacao,
    builder: (context, state) {
      final cId = state.pathParameters['cId']!;
      final oId = state.pathParameters['oId']!;
      final loteId = state.pathParameters['loteId']!;
      return AccessGuard(
        construtoraId: cId,
        obraId: oId,
        module: 'validacao',
        child: ValidacaoFormScreen(
          construtoraId: cId,
          obraId: oId,
          loteId: loteId,
        ),
      );
    },
  ),
  GoRoute(
    path: ValidacaoPaths.editarValidacao,
    builder: (context, state) {
      final cId = state.pathParameters['cId']!;
      final oId = state.pathParameters['oId']!;
      final loteId = state.pathParameters['loteId']!;
      final validacaoId = state.pathParameters['validacaoId']!;
      return AccessGuard(
        construtoraId: cId,
        obraId: oId,
        module: 'validacao',
        child: ValidacaoFormScreen(
          construtoraId: cId,
          obraId: oId,
          loteId: loteId,
          validacaoId: validacaoId,
        ),
      );
    },
  ),
];

/// Rotas de validação aninhadas sob `:loteId` na hierarquia de loteamentos.
List<RouteBase> get loteNestedValidacaoRoutes => [
  GoRoute(
    path: ValidacaoPaths.nestedValidacoes,
    builder: (context, state) {
      final cId = state.pathParameters['cId']!;
      final loteamentoId = state.pathParameters['loteamentoId']!;
      final quadraId = state.pathParameters['quadraId']!;
      final loteId = state.pathParameters['loteId']!;
      return AccessGuard(
        construtoraId: cId,
        loteamentoId: loteamentoId,
        module: 'validacao',
        child: _ResolvedObraValidacaoScope(
          construtoraId: cId,
          loteamentoId: loteamentoId,
          builder: (oId) => LoteValidacoesScreen(
            construtoraId: cId,
            obraId: oId,
            loteId: loteId,
            loteamentoId: loteamentoId,
            quadraId: quadraId,
          ),
        ),
      );
    },
    routes: [
      GoRoute(
        path: ValidacaoPaths.nestedNovaValidacao,
        builder: (context, state) {
          final cId = state.pathParameters['cId']!;
          final loteamentoId = state.pathParameters['loteamentoId']!;
          final quadraId = state.pathParameters['quadraId']!;
          final loteId = state.pathParameters['loteId']!;
          return AccessGuard(
            construtoraId: cId,
            loteamentoId: loteamentoId,
            module: 'validacao',
            child: _ResolvedObraValidacaoScope(
              construtoraId: cId,
              loteamentoId: loteamentoId,
              builder: (oId) => ValidacaoFormScreen(
                construtoraId: cId,
                obraId: oId,
                loteId: loteId,
                loteamentoId: loteamentoId,
                quadraId: quadraId,
              ),
            ),
          );
        },
      ),
      GoRoute(
        path: ValidacaoPaths.nestedEditarValidacao,
        builder: (context, state) {
          final cId = state.pathParameters['cId']!;
          final loteamentoId = state.pathParameters['loteamentoId']!;
          final quadraId = state.pathParameters['quadraId']!;
          final loteId = state.pathParameters['loteId']!;
          final validacaoId = state.pathParameters['validacaoId']!;
          return AccessGuard(
            construtoraId: cId,
            loteamentoId: loteamentoId,
            module: 'validacao',
            child: _ResolvedObraValidacaoScope(
              construtoraId: cId,
              loteamentoId: loteamentoId,
              builder: (oId) => ValidacaoFormScreen(
                construtoraId: cId,
                obraId: oId,
                loteId: loteId,
                validacaoId: validacaoId,
                loteamentoId: loteamentoId,
                quadraId: quadraId,
              ),
            ),
          );
        },
      ),
    ],
  ),
];

class _ResolvedObraValidacaoScope extends ConsumerWidget {
  final String construtoraId;
  final String loteamentoId;
  final Widget Function(String obraId) builder;

  const _ResolvedObraValidacaoScope({
    required this.construtoraId,
    required this.loteamentoId,
    required this.builder,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final effectiveObraAsync = ref.watch(
      effectiveLoteamentoObraIdProvider((
        construtoraId: construtoraId,
        loteamentoId: loteamentoId,
      )),
    );
    if (effectiveObraAsync.isLoading && !effectiveObraAsync.hasValue) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final obraId = effectiveObraAsync.value ?? loteamentoId;
    return builder(obraId);
  }
}
