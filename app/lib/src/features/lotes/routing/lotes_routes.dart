import 'package:go_router/go_router.dart';

import '../presentation/lotes_list_screen.dart';
import '../presentation/add_lote_screen.dart';
import '../presentation/lote_detail_screen.dart';
import '../../../common_widgets/access_guard.dart';
import '../../etapas/routing/etapas_routes.dart';
import '../../validacao/routing/validacao_routes.dart';

abstract class LotesPaths {
  static const list = 'lotes';
  static const novo = 'novo';
  static const detalhes = 'detalhes';
}

List<RouteBase> get lotesRoutes => [
  GoRoute(
    path: LotesPaths.list,
    builder: (context, state) {
      final cId = state.pathParameters['cId']!;
      final loteamentoId = state.pathParameters['loteamentoId']!;
      final quadraId = state.pathParameters['quadraId']!;
      return AccessGuard(
        construtoraId: cId,
        loteamentoId: loteamentoId,
        module: 'lotes',
        child: LotesListScreen(
          construtoraId: cId,
          loteamentoId: loteamentoId,
          quadraId: quadraId,
        ),
      );
    },
    routes: [
      GoRoute(
        path: LotesPaths.novo,
        builder: (context, state) {
          final cId = state.pathParameters['cId']!;
          final loteamentoId = state.pathParameters['loteamentoId']!;
          final quadraId = state.pathParameters['quadraId']!;
          return AccessGuard(
            construtoraId: cId,
            loteamentoId: loteamentoId,
            module: 'lotes',
            adminOnly: true,
            child: AddLoteScreen(
              construtoraId: cId,
              loteamentoId: loteamentoId,
              quadraId: quadraId,
            ),
          );
        },
      ),
      GoRoute(
        path: ':loteId',
        redirect: (context, state) => state.uri.path == state.matchedLocation
            ? state.uri
                  .replace(path: '${state.matchedLocation}/etapas')
                  .toString()
            : null,
        routes: [
          GoRoute(
            path: LotesPaths.detalhes,
            builder: (context, state) {
              final cId = state.pathParameters['cId']!;
              final loteamentoId = state.pathParameters['loteamentoId']!;
              final quadraId = state.pathParameters['quadraId']!;
              final loteId = state.pathParameters['loteId']!;
              return AccessGuard(
                construtoraId: cId,
                loteamentoId: loteamentoId,
                module: 'lotes',
                child: LoteDetailScreen(
                  construtoraId: cId,
                  loteamentoId: loteamentoId,
                  quadraId: quadraId,
                  loteId: loteId,
                ),
              );
            },
          ),
          ...etapasRoutes,
          ...loteNestedValidacaoRoutes,
        ],
      ),
    ],
  ),
];
