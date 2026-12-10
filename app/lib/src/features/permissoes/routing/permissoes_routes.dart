import 'package:go_router/go_router.dart';

import '../../../common_widgets/access_guard.dart';
import '../presentation/permissoes_screen.dart';

/// Constantes de path para permissões de acesso.
abstract class PermissoesPaths {
  static const root = 'permissoes';

  static String forConstrutora(String cId, {String? uid}) {
    final base = '/construtoras/$cId/permissoes';
    if (uid != null && uid.isNotEmpty) {
      return '$base?uid=${Uri.encodeQueryComponent(uid)}';
    }
    return base;
  }
}

/// Rotas da feature Permissões.
List<RouteBase> get permissoesRoutes => [
  GoRoute(
    path: PermissoesPaths.root,
    builder: (context, state) {
      final cId = state.pathParameters['cId']!;
      final uid = state.uri.queryParameters['uid'];
      return AccessGuard(
        construtoraId: cId,
        adminOnly: true,
        child: PermissoesScreen(construtoraId: cId, initialUserId: uid),
      );
    },
  ),
];
