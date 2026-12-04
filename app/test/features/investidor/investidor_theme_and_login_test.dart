import 'package:app/src/features/authentication/data/auth_repository.dart';
import 'package:app/src/features/authentication/data/user_repository.dart';
import 'package:app/src/features/authentication/presentation/login_screen.dart';
import 'package:app/src/features/construtoras/domain/construtora.dart';
import 'package:app/src/features/construtoras/presentation/user_construtoras_provider.dart';
import 'package:app/src/features/investidor/application/investidor_providers.dart';
import 'package:app/src/features/investidor/domain/investidor_models.dart';
import 'package:app/src/features/investidor/presentation/screens/investidor_dashboard_screen.dart';
import 'package:app/src/features/investidor/presentation/theme/investidor_theme.dart';
import 'package:app/src/features/investidor/routing/investidor_routes.dart';
import 'package:app/src/features/notifications/data/notifications_repository.dart';
import 'package:app/src/features/obras/presentation/current_permissions_provider.dart';
import 'package:app/src/routing/app_router.dart';
import 'package:app/src/sync/sync_indicator.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _FakeAuthRepository extends Fake implements AuthRepository {
  @override
  User? get currentUser => null;

  @override
  Stream<User?> authStateChanges() => Stream.value(null);

  @override
  Future<void> signOut() async {}
}

class _FakeUser extends Fake implements User {
  @override
  final String uid;

  @override
  final String? email;

  @override
  final String? displayName;

  _FakeUser(this.uid, this.displayName, this.email);
}

InvestidorProfile _buildProfile({
  required StatusAprovacao status,
  String nome = 'Henrique Vasconcelos',
}) {
  final now = DateTime(2026, 6, 1);
  return InvestidorProfile(
    uid: 'inv-1',
    nome: nome,
    email: 'henrique@vasconcelos.inv.br',
    cpf: '12345678901',
    telefone: '11999998888',
    statusAprovacao: status,
    construtoraId: 'const-1',
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  group('LoginScreen modernizado', () {
    testWidgets(
      'renderiza split-screen no desktop sem overflow, sem botões Google/Apple, com alternador de perfil e tema Obsidian/Aurora',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(home: LoginScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('SIGO'), findsOneWidget);
        expect(
          find.text('Sistema Inteligente de Gestão de Obras'),
          findsOneWidget,
        );
        expect(find.byType(Image), findsOneWidget);
        expect(find.byType(TextFormField), findsNWidgets(2));
        expect(find.text('Google'), findsNothing);
        expect(find.text('Apple'), findsNothing);

        // Padrão inicia em Sou Investidor + tema Obsidian (escuro)
        expect(find.text('Acesse sua carteira'), findsOneWidget);
        expect(find.text('Sou investidor? Criar conta'), findsOneWidget);

        final scaffoldBefore = tester.widget<Scaffold>(find.byType(Scaffold));
        expect(
          scaffoldBefore.backgroundColor,
          InvestidorThemeExtension.obsidianDark.surfaceBase,
        );

        // Alterna para Equipe / Construtora
        await tester.tap(find.byKey(const Key('login-mode-construtora')));
        await tester.pumpAndSettle();
        expect(find.text('Acesso operacional'), findsOneWidget);
        expect(find.text('Sou investidor? Criar conta'), findsNothing);

        // Volta para Sou Investidor
        await tester.tap(find.byKey(const Key('login-mode-investidor')));
        await tester.pumpAndSettle();
        expect(find.text('Acesse sua carteira'), findsOneWidget);
        expect(find.text('Sou investidor? Criar conta'), findsOneWidget);

        // Alterna tema para Aurora (claro)
        await tester.tap(find.byKey(const Key('investidor-theme-toggle')));
        await tester.pumpAndSettle();
        final scaffoldAfter = tester.widget<Scaffold>(find.byType(Scaffold));
        expect(
          scaffoldAfter.backgroundColor,
          InvestidorThemeExtension.auroraLight.surfaceBase,
        );

        // Alterna visibilidade da senha
        final passwordFieldBefore = tester.widget<EditableText>(
          find.descendant(
            of: find.byType(TextFormField).last,
            matching: find.byType(EditableText),
          ),
        );
        expect(passwordFieldBefore.obscureText, isTrue);

        await tester.tap(find.byKey(const Key('login-toggle-password')));
        await tester.pumpAndSettle();
        final passwordFieldAfter = tester.widget<EditableText>(
          find.descendant(
            of: find.byType(TextFormField).last,
            matching: find.byType(EditableText),
          ),
        );
        expect(passwordFieldAfter.obscureText, isFalse);
      },
    );

    testWidgets('renderiza em mobile 360x800 sem RenderFlex overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: LoginScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('SIGO'), findsOneWidget);
      expect(find.text('Sou investidor? Criar conta'), findsOneWidget);
    });
  });

  group('Rota alias /investidor/login', () {
    Future<GoRouter> pumpRouter(
      WidgetTester tester, {
      required User? user,
      required InvestidorProfile? investidorProfile,
    }) async {
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
          authStateChangesProvider.overrideWithValue(AsyncValue.data(user)),
          trustedDevProvider.overrideWithValue(const AsyncValue.data(false)),
          currentInvestidorProfileProvider.overrideWithValue(
            AsyncValue.data(investidorProfile),
          ),
          currentAppUserProvider.overrideWithValue(const AsyncValue.data(null)),
          unreadNotificationsCountProvider.overrideWithValue(0),
          syncQueueStreamProvider.overrideWith((ref) => Stream.value(const [])),
          meusAportesProvider.overrideWith((ref) => Stream.value(const [])),
          userConstrutorasProvider.overrideWith((ref) async => <Construtora>[]),
          construtorasPublicasProvider.overrideWith((ref) async => const []),
          construtoraPermissionProvider('c1').overrideWith(
            (ref) => Stream.value(null),
          ),
        ],
      );
      addTearDown(container.dispose);

      final router = container.read(routerProvider);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      return router;
    }

    testWidgets(
      'usuário deslogado pode acessar /investidor/login diretamente e investidor aprovado/pendente é redirecionado corretamente',
      (tester) async {
        final router = await pumpRouter(
          tester,
          user: null,
          investidorProfile: null,
        );

        router.go(InvestidorPaths.login);
        await tester.pumpAndSettle();
        expect(router.state.uri.path, InvestidorPaths.login);
        expect(find.byType(LoginScreen), findsOneWidget);
        expect(find.text('Acesse sua carteira'), findsOneWidget);

        // Investidor aprovado em /investidor/login vai para dashboard
        final routerApproved = await pumpRouter(
          tester,
          user: _FakeUser('inv-1', 'Henrique', 'henrique@teste.com'),
          investidorProfile: _buildProfile(status: StatusAprovacao.aprovado),
        );
        routerApproved.go(InvestidorPaths.login);
        await tester.pumpAndSettle();
        expect(routerApproved.state.uri.path, InvestidorPaths.dashboard);

        // Investidor pendente em /investidor/login vai para aguardando
        final routerPending = await pumpRouter(
          tester,
          user: _FakeUser('inv-1', 'Henrique', 'henrique@teste.com'),
          investidorProfile: _buildProfile(status: StatusAprovacao.pendente),
        );
        routerPending.go(InvestidorPaths.login);
        await tester.pumpAndSettle();
        expect(routerPending.state.uri.path, InvestidorPaths.aguardando);
      },
    );
  });

  group('InvestidorDashboardScreen tema e shell responsivo', () {
    testWidgets(
      'desktop (1280x800) usa navegação horizontal sem NavigationBar e alterna Obsidian ↔ Aurora',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
              currentInvestidorProfileProvider.overrideWith(
                (ref) => Stream.value(
                  _buildProfile(status: StatusAprovacao.aprovado),
                ),
              ),
              meusAportesProvider.overrideWith(
                (ref) => Stream.value(const []),
              ),
            ],
            child: const MaterialApp(home: InvestidorDashboardScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(NavigationBar), findsNothing);
        expect(find.text('Início'), findsOneWidget);
        expect(find.text('Documentos'), findsOneWidget);
        expect(find.text('Perfil'), findsOneWidget);

        final scaffoldDark = tester.widget<Scaffold>(find.byType(Scaffold));
        expect(
          scaffoldDark.backgroundColor,
          InvestidorThemeExtension.obsidianDark.surfaceBase,
        );

        await tester.tap(find.byKey(const Key('investidor-theme-toggle')));
        await tester.pumpAndSettle();

        final scaffoldLight = tester.widget<Scaffold>(find.byType(Scaffold));
        expect(
          scaffoldLight.backgroundColor,
          InvestidorThemeExtension.auroraLight.surfaceBase,
        );
      },
    );

    testWidgets('mobile (390x844) exibe NavigationBar inferior sem overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
            currentInvestidorProfileProvider.overrideWith(
              (ref) => Stream.value(
                _buildProfile(status: StatusAprovacao.aprovado),
              ),
            ),
            meusAportesProvider.overrideWith(
              (ref) => Stream.value(const []),
            ),
          ],
          child: const MaterialApp(home: InvestidorDashboardScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(NavigationBar), findsOneWidget);
    });
  });
}
