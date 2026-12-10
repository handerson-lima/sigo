import 'package:app/src/common_widgets/sigo_sidebar.dart';
import 'package:app/src/design_system/sigo_theme.dart';
import 'package:app/src/features/authentication/data/user_repository.dart';
import 'package:app/src/features/construtoras/domain/membro.dart';
import 'package:app/src/features/construtoras/presentation/membros_providers.dart';
import 'package:app/src/features/obras/domain/obra.dart';
import 'package:app/src/features/obras/domain/obra_member.dart';
import 'package:app/src/features/obras/presentation/current_permissions_provider.dart';
import 'package:app/src/features/permissoes/data/permissoes_repository.dart';
import 'package:app/src/features/permissoes/presentation/permissoes_screen.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final adminMembro = Membro(
    uid: 'u-admin',
    isAdmin: true,
    isOwner: false,
    role: 'admin',
    email: 'admin@empresa.com',
    displayName: 'Carlos Admin',
  );

  final operarioMembro = Membro(
    uid: 'u-op',
    isAdmin: false,
    isOwner: false,
    role: 'operario',
    email: 'joao@empresa.com',
    displayName: 'João Operário',
    modules: const ['lotes'],
  );

  final obra1 = Obra(
    id: 'obra-1',
    construtoraId: 'c1',
    name: 'Residencial Aurora',
    createdAt: DateTime(2026),
    isActive: true,
  );

  final vinculoObra1 = ObraMember(
    userId: 'u-op',
    isAdmin: false,
    isActive: true,
    modules: const ['diario'],
    joinedAt: DateTime(2026),
  );

  void configureDesktopViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(1440, 960);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  Widget buildTestApp({
    required PermissoesRepository repo,
    String? initialUserId,
  }) {
    return ProviderScope(
      overrides: [
        trustedDevProvider.overrideWith((ref) => Stream.value(false)),
        construtoraPermissionProvider('c1').overrideWith(
          (ref) => Stream.value({'isActive': true, 'isAdmin': true}),
        ),
        membrosProvider('c1').overrideWith(
          (ref) => Stream.value([adminMembro, operarioMembro]),
        ),
        obrasDaConstrutoraProvider('c1').overrideWith(
          (ref) => Stream.value([obra1]),
        ),
        obrasAtivasProvider('c1').overrideWith((ref) => Stream.value([obra1])),
        obrasELoteamentosAtivosProvider('c1').overrideWith(
          (ref) => Stream.value([obra1]),
        ),
        obraMembersProvider((construtoraId: 'c1', obraId: 'obra-1')).overrideWith(
          (ref) => Stream.value([vinculoObra1]),
        ),
        permissoesRepositoryProvider.overrideWithValue(repo),
      ],
      child: MaterialApp(
        theme: SigoTheme.lightTheme,
        home: PermissoesScreen(
          construtoraId: 'c1',
          initialUserId: initialUserId,
        ),
      ),
    );
  }

  testWidgets('exibe banner de acesso total automático para admin', (
    tester,
  ) async {
    configureDesktopViewport(tester);
    final repo = PermissoesRepository(
      null,
      checkConnectivity: () async => [ConnectivityResult.wifi],
      callSetPermissions: (_) async => {'ok': true},
    );

    await tester.pumpWidget(buildTestApp(repo: repo, initialUserId: 'u-admin'));
    await tester.pumpAndSettle();

    expect(find.text('Acesso total automático'), findsAtLeastNWidgets(1));
    expect(
      find.textContaining('Administradores e Proprietários têm acesso irrestrito'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('permissoes-salvar-btn')), findsNothing);
  });

  testWidgets(
    'permite ligar módulo organizacional, aplicar preset, descartar e salvar via setMemberPermissions',
    (tester) async {
      configureDesktopViewport(tester);
      final calls = <Map<String, dynamic>>[];
      final repo = PermissoesRepository(
        null,
        checkConnectivity: () async => [ConnectivityResult.wifi],
        callSetPermissions: (data) async {
          calls.add(data);
          return {'ok': true};
        },
      );

      await tester.pumpWidget(buildTestApp(repo: repo, initialUserId: 'u-op'));
      await tester.pumpAndSettle();

      // Liga o módulo financeiro na organização
      final finSwitch = find.byKey(const Key('org-switch-financeiro'));
      await tester.ensureVisible(finSwitch);
      await tester.tap(finSwitch);
      await tester.pumpAndSettle();

      expect(find.text('1 alteração(ões) não salva(s)'), findsOneWidget);

      // Descarta e verifica que a barra desaparece
      await tester.tap(find.text('Descartar'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('permissoes-salvar-btn')), findsNothing);

      // Aplica preset Almoxarife (estoque + fornecedores na org; estoque + compras na obra)
      final presetChip = find.byKey(const Key('preset-almoxarife'));
      await tester.ensureVisible(presetChip);
      await tester.tap(presetChip);
      await tester.pumpAndSettle();

      // Verifica badge de herança na obra-1 para 'estoque'
      expect(find.text('Herdado da organização'), findsAtLeastNWidgets(1));

      // Salva
      await tester.tap(find.byKey(const Key('permissoes-salvar-btn')));
      await tester.pumpAndSettle();

      expect(calls.length, 1);
      expect(calls.first['construtoraId'], 'c1');
      expect(calls.first['userId'], 'u-op');
      expect(
        calls.first['construtoraModules'],
        containsAll(['estoque', 'fornecedores']),
      );
      expect(
        calls.first['obraPermissions']['obra-1']['modules'],
        containsAll(['compras', 'estoque']),
      );
    },
  );

  testWidgets('visão Matriz permite marcar módulo na tabela e salvar', (
    tester,
  ) async {
    configureDesktopViewport(tester);
    final calls = <Map<String, dynamic>>[];
    final repo = PermissoesRepository(
      null,
      checkConnectivity: () async => [ConnectivityResult.wifi],
      callSetPermissions: (data) async {
        calls.add(data);
        return {'ok': true};
      },
    );

    await tester.pumpWidget(buildTestApp(repo: repo, initialUserId: 'u-op'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Matriz'));
    await tester.pumpAndSettle();

    final checkbox = find.byKey(const Key('matriz-u-op-investidores'));
    await tester.ensureVisible(checkbox);
    await tester.tap(checkbox);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('permissoes-salvar-btn')));
    await tester.pumpAndSettle();

    expect(calls.length, 1);
    expect(calls.first['userId'], 'u-op');
    expect(
      calls.first['construtoraModules'],
      containsAll(['lotes', 'investidores']),
    );
  });

  testWidgets('exibe erro quando dispositivo está offline ao salvar', (
    tester,
  ) async {
    configureDesktopViewport(tester);
    var called = false;
    final repo = PermissoesRepository(
      null,
      checkConnectivity: () async => [ConnectivityResult.none],
      callSetPermissions: (_) async {
        called = true;
        return {'ok': true};
      },
    );

    await tester.pumpWidget(buildTestApp(repo: repo, initialUserId: 'u-op'));
    await tester.pumpAndSettle();

    final finSwitch = find.byKey(const Key('org-switch-financeiro'));
    await tester.ensureVisible(finSwitch);
    await tester.tap(finSwitch);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('permissoes-salvar-btn')));
    await tester.pumpAndSettle();

    expect(called, isFalse);
    expect(find.text(mensagemSemConexaoPermissoes), findsOneWidget);
  });

  testWidgets('SigoSidebar exibe Permissões para admin e oculta para operário', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('sidebar-admin'),
        overrides: [
          trustedDevProvider.overrideWith((ref) => Stream.value(false)),
          construtoraPermissionProvider('c1').overrideWith(
            (ref) => Stream.value({'isActive': true, 'isAdmin': true}),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: SigoSidebar(activeRoute: '/construtoras/c1/permissoes'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Permissões'), findsOneWidget);

    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('sidebar-operario'),
        overrides: [
          trustedDevProvider.overrideWith((ref) => Stream.value(false)),
          construtoraPermissionProvider('c1').overrideWith(
            (ref) => Stream.value({
              'isActive': true,
              'isAdmin': false,
              'modules': ['financeiro'],
            }),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: SigoSidebar(activeRoute: '/construtoras/c1/financeiro'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Permissões'), findsNothing);
    expect(find.text('Financeiro'), findsOneWidget);
  });
}
