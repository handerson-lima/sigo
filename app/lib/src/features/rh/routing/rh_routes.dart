import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../common_widgets/access_guard.dart';
import '../presentation/funcionarios_list_screen.dart';
import '../presentation/funcionario_form_screen.dart';
import '../presentation/chamadas_list_screen.dart';
import '../presentation/chamada_form_screen.dart';

/// Constantes de path para RH.
abstract class RhPaths {
  static const funcionarios = 'rh/funcionarios';
  static const equipes = 'rh/equipes';
  static const novoFuncionario = 'rh/funcionarios/novo';
  static const editarFuncionario = 'rh/funcionarios/:fId/editar';
  static const chamadas = 'obra/:oId/rh/chamadas';
  static const novaChamada = 'obra/:oId/rh/chamadas/nova';
  static const editarChamada = 'obra/:oId/rh/chamadas/:chId';

  static String rhFor(String cId) => '/construtoras/$cId/rh';
  static String funcionariosFor(String cId) =>
      '/construtoras/$cId/rh/funcionarios';
  static String equipesFor(String cId) => '/construtoras/$cId/rh/equipes';
  static String novoFuncionarioFor(String cId) =>
      '/construtoras/$cId/rh/funcionarios/novo';
  static String editarFuncionarioFor(String cId, String fId) =>
      '/construtoras/$cId/rh/funcionarios/$fId/editar';
  static String chamadasFor(String cId, String oId) =>
      '/construtoras/$cId/obra/$oId/rh/chamadas';
  static String novaChamadaFor(String cId, String oId) =>
      '/construtoras/$cId/obra/$oId/rh/chamadas/nova';
  static String editarChamadaFor(String cId, String oId, String chId) =>
      '/construtoras/$cId/obra/$oId/rh/chamadas/$chId';
}

/// Rotas do módulo de RH (funcionários + chamadas).
List<RouteBase> get rhRoutes => [
  GoRoute(
    path: RhPaths.funcionarios,
    pageBuilder: (context, state) {
      final cId = state.pathParameters['cId']!;
      return NoTransitionPage(
        key: ValueKey('rh_hub_$cId'),
        child: AccessGuard(
          construtoraId: cId,
          module: 'rh',
          child: FuncionariosListScreen(construtoraId: cId),
        ),
      );
    },
  ),
  GoRoute(
    path: RhPaths.equipes,
    pageBuilder: (context, state) {
      final cId = state.pathParameters['cId']!;
      return NoTransitionPage(
        key: ValueKey('rh_hub_$cId'),
        child: AccessGuard(
          construtoraId: cId,
          module: 'rh',
          child: FuncionariosListScreen(construtoraId: cId, initialTabIndex: 1),
        ),
      );
    },
  ),
  GoRoute(
    path: RhPaths.novoFuncionario,
    builder: (context, state) {
      final cId = state.pathParameters['cId']!;
      return AccessGuard(
        construtoraId: cId,
        module: 'rh',
        child: FuncionarioFormScreen(construtoraId: cId),
      );
    },
  ),
  GoRoute(
    path: RhPaths.editarFuncionario,
    builder: (context, state) {
      final cId = state.pathParameters['cId']!;
      final fId = state.pathParameters['fId']!;
      return AccessGuard(
        construtoraId: cId,
        module: 'rh',
        child: FuncionarioFormScreen(construtoraId: cId, funcionarioId: fId),
      );
    },
  ),
  GoRoute(
    path: RhPaths.chamadas,
    builder: (context, state) {
      final cId = state.pathParameters['cId']!;
      final oId = state.pathParameters['oId']!;
      return AccessGuard(
        construtoraId: cId,
        obraId: oId,
        module: 'rh',
        child: ChamadasListScreen(construtoraId: cId, obraId: oId),
      );
    },
  ),
  GoRoute(
    path: RhPaths.novaChamada,
    builder: (context, state) {
      final cId = state.pathParameters['cId']!;
      final oId = state.pathParameters['oId']!;
      return AccessGuard(
        construtoraId: cId,
        obraId: oId,
        module: 'rh',
        child: ChamadaFormScreen(construtoraId: cId, obraId: oId),
      );
    },
  ),
  GoRoute(
    path: RhPaths.editarChamada,
    builder: (context, state) {
      final cId = state.pathParameters['cId']!;
      final oId = state.pathParameters['oId']!;
      final chId = state.pathParameters['chId']!;
      return AccessGuard(
        construtoraId: cId,
        obraId: oId,
        module: 'rh',
        child: ChamadaFormScreen(
          construtoraId: cId,
          obraId: oId,
          chamadaId: chId,
        ),
      );
    },
  ),
];
