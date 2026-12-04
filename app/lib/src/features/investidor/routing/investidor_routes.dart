import 'package:go_router/go_router.dart';

import '../../authentication/presentation/login_screen.dart';
import '../presentation/screens/admin_investidores_screen.dart';
import '../presentation/screens/investidor_aguardando_screen.dart';
import '../presentation/screens/investidor_cadastro_screen.dart';
import '../presentation/screens/investidor_dashboard_screen.dart';
import '../presentation/screens/investidor_documentos_screen.dart';
import '../presentation/screens/investidor_lote_detalhe_screen.dart';
import '../presentation/screens/investidor_perfil_screen.dart';

/// Caminhos de navegação do Portal do Investidor.
abstract final class InvestidorPaths {
  static const String login = '/investidor/login';
  static const String cadastro = '/investidor/cadastro';
  static const String aguardando = '/investidor/aguardando-aprovacao';
  static const String dashboard = '/investidor/dashboard';
  static const String loteDetalhe = '/investidor/lote/:loteId';
  static const String documentos = '/investidor/documentos';
  static const String perfil = '/investidor/perfil';
  static const String adminInvestidores = '/admin/investidores';

  static String lote(String loteId) => '/investidor/lote/$loteId';
}

/// Rotas do Portal do Investidor registradas no `GoRouter` principal.
List<RouteBase> get investidorRoutes => [
  GoRoute(
    path: InvestidorPaths.login,
    builder: (context, state) =>
        const LoginScreen(initialMode: LoginPortalMode.investidor),
  ),
  GoRoute(
    path: InvestidorPaths.cadastro,
    builder: (context, state) => InvestidorCadastroScreen(
      initialConstrutoraId: state.uri.queryParameters['construtoraId'],
    ),
  ),
  GoRoute(
    path: InvestidorPaths.aguardando,
    builder: (context, state) => const InvestidorAguardandoScreen(),
  ),
  GoRoute(
    path: InvestidorPaths.dashboard,
    builder: (context, state) => const InvestidorDashboardScreen(),
  ),
  GoRoute(
    path: InvestidorPaths.loteDetalhe,
    builder: (context, state) => InvestidorLoteDetalheScreen(
      loteId: state.pathParameters['loteId'] ?? '',
    ),
  ),
  GoRoute(
    path: InvestidorPaths.documentos,
    builder: (context, state) => const InvestidorDocumentosScreen(),
  ),
  GoRoute(
    path: InvestidorPaths.perfil,
    builder: (context, state) => const InvestidorPerfilScreen(),
  ),
  GoRoute(
    path: InvestidorPaths.adminInvestidores,
    redirect: (context, state) {
      final construtoraId = state.uri.queryParameters['construtoraId']?.trim();
      if (construtoraId != null && construtoraId.isNotEmpty) {
        return '/construtoras/${Uri.encodeComponent(construtoraId)}/investidores';
      }
      return '/';
    },
    builder: (context, state) => AdminInvestidoresScreen(
      construtoraId: state.uri.queryParameters['construtoraId'] ?? '',
    ),
  ),
];
