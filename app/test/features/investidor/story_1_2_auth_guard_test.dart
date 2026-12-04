import 'dart:async';

import 'package:app/src/features/authentication/data/auth_repository.dart';
import 'package:app/src/features/authentication/data/user_repository.dart';
import 'package:app/src/features/authentication/domain/app_user.dart';
import 'package:app/src/features/construtoras/domain/construtora.dart';
import 'package:app/src/features/construtoras/presentation/user_construtoras_provider.dart';
import 'package:app/src/features/investidor/application/investidor_providers.dart';
import 'package:app/src/features/investidor/data/investidor_repository.dart';
import 'package:app/src/features/investidor/domain/investidor_models.dart';
import 'package:app/src/features/investidor/presentation/screens/investidor_aguardando_screen.dart';
import 'package:app/src/features/investidor/presentation/screens/investidor_cadastro_screen.dart';
import 'package:app/src/features/investidor/presentation/screens/investidor_dashboard_screen.dart';
import 'package:app/src/features/investidor/presentation/screens/investidor_perfil_screen.dart';
import 'package:app/src/features/investidor/routing/investidor_routes.dart';
import 'package:app/src/features/notifications/data/notifications_repository.dart';
import 'package:app/src/features/obras/presentation/current_permissions_provider.dart';
import 'package:app/src/routing/app_router.dart';
import 'package:app/src/sync/sync_indicator.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _FailingInvestidorRepository extends InvestidorRepository {
  _FailingInvestidorRepository(super.firestore);

  @override
  Future<void> criarPerfilInvestidor(InvestidorProfile profile) async {
    throw Exception('Falha simulada ao criar perfil');
  }
}

class _FakeUser implements User {
  @override
  final String uid;
  @override
  final String? displayName;
  @override
  final String? email;

  _FakeUser(this.uid, this.displayName, this.email);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SpyAuthRepository implements AuthRepository {
  int signOutCalls = 0;

  @override
  User? get currentUser => null;

  @override
  Stream<User?> authStateChanges() => Stream.value(null);

  @override
  Future<void> signOut() async {
    signOutCalls++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

InvestidorProfile _buildProfile({
  required StatusAprovacao status,
  String uid = 'inv-1',
  String nome = 'Carlos Investidor',
  String email = 'carlos@investidor.com',
  String cpf = '12345678901',
  String construtoraId = 'const-1',
}) {
  final now = DateTime(2026, 1, 1);
  return InvestidorProfile(
    uid: uid,
    nome: nome,
    email: email,
    cpf: cpf,
    telefone: '11999998888',
    statusAprovacao: status,
    construtoraId: construtoraId,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  group('InvestidorCadastroScreen', () {
    testWidgets('valida campos obrigatórios, CPF de 11 dígitos e senha >= 8', (
      tester,
    ) async {
      var called = false;
      final router = GoRouter(
        initialLocation: InvestidorPaths.cadastro,
        routes: [
          GoRoute(
            path: InvestidorPaths.cadastro,
            builder: (context, state) => InvestidorCadastroScreen(
              onRegister: ({
                required email,
                required password,
                required nome,
                required construtoraId,
                required cpf,
                required telefone,
              }) async {
                called = true;
                return 'uid-1';
              },
            ),
          ),
          GoRoute(
            path: InvestidorPaths.aguardando,
            builder: (context, state) => const Scaffold(body: Text('Aguardando')),
          ),
          GoRoute(
            path: '/login',
            builder: (context, state) => const Scaffold(body: Text('Login')),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            construtorasPublicasProvider.overrideWith(
              (ref) async => const [
                ConstrutoraPublica(id: 'c1', nome: 'Construtora Horizonte'),
              ],
            ),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      // Submissão vazia deve exibir erros de validação
      await tester.ensureVisible(
        find.byKey(const Key('cadastro-submit-button')),
      );
      await tester.tap(find.byKey(const Key('cadastro-submit-button')));
      await tester.pumpAndSettle();

      expect(find.text('Selecione a construtora.'), findsOneWidget);
      expect(find.text('Informe seu nome completo'), findsOneWidget);
      expect(
        find.text('Informe um CPF válido com 11 dígitos numéricos'),
        findsOneWidget,
      );
      expect(find.text('Informe seu telefone'), findsOneWidget);
      expect(find.text('Informe seu e-mail'), findsOneWidget);
      expect(
        find.text('A senha deve ter no mínimo 8 caracteres'),
        findsOneWidget,
      );
      expect(find.text('Confirme sua senha'), findsOneWidget);
      expect(called, isFalse);

      // Preencher CPF inválido, senha curta e confirmação divergente
      final dropdownFinder = find.byKey(
        const Key('investidor-construtora-dropdown'),
      );
      await tester.ensureVisible(dropdownFinder);
      await tester.tap(dropdownFinder);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Construtora Horizonte').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('cadastro-nome-field')),
        'Ana Souza',
      );
      await tester.enterText(
        find.byKey(const Key('cadastro-cpf-field')),
        '12345',
      );
      await tester.enterText(
        find.byKey(const Key('cadastro-telefone-field')),
        '11999998888',
      );
      await tester.enterText(
        find.byKey(const Key('cadastro-email-field')),
        'ana@teste.com',
      );
      await tester.enterText(
        find.byKey(const Key('cadastro-senha-field')),
        '1234567',
      );
      await tester.enterText(
        find.byKey(const Key('cadastro-confirmar-senha-field')),
        'diferente',
      );

      await tester.ensureVisible(
        find.byKey(const Key('cadastro-submit-button')),
      );
      await tester.tap(find.byKey(const Key('cadastro-submit-button')));
      await tester.pumpAndSettle();

      expect(
        find.text('Informe um CPF válido com 11 dígitos numéricos'),
        findsOneWidget,
      );
      expect(
        find.text('A senha deve ter no mínimo 8 caracteres'),
        findsOneWidget,
      );
      expect(find.text('As senhas não conferem'), findsOneWidget);
      expect(called, isFalse);
    });

    testWidgets(
      'pré-preenche initialConstrutoraId, submete via onRegister e navega para aguardando',
      (tester) async {
        Map<String, String>? captured;
        final router = GoRouter(
          initialLocation: '${InvestidorPaths.cadastro}?construtoraId=const-99',
          routes: [
            GoRoute(
              path: InvestidorPaths.cadastro,
              builder: (context, state) => InvestidorCadastroScreen(
                initialConstrutoraId:
                    state.uri.queryParameters['construtoraId'],
                onRegister: ({
                  required email,
                  required password,
                  required nome,
                  required construtoraId,
                  required cpf,
                  required telefone,
                }) async {
                  captured = {
                    'email': email,
                    'password': password,
                    'nome': nome,
                    'construtoraId': construtoraId,
                    'cpf': cpf,
                    'telefone': telefone,
                  };
                  return 'uid-99';
                },
              ),
            ),
            GoRoute(
              path: InvestidorPaths.aguardando,
              builder: (context, state) =>
                  const Scaffold(body: Text('Tela Aguardando')),
            ),
            GoRoute(
              path: '/login',
              builder: (context, state) => const Scaffold(body: Text('Login')),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              construtorasPublicasProvider.overrideWith(
                (ref) async => const [
                  ConstrutoraPublica(id: 'const-99', nome: 'Construtora Alpha'),
                ],
              ),
            ],
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('cadastro-construtora-field')),
          findsNothing,
        );
        expect(
          find.text('Construtora selecionada: Construtora Alpha'),
          findsOneWidget,
        );

        await tester.enterText(
          find.byKey(const Key('cadastro-nome-field')),
          'João Investidor',
        );
        await tester.enterText(
          find.byKey(const Key('cadastro-cpf-field')),
          '123.456.789-01',
        );
        await tester.enterText(
          find.byKey(const Key('cadastro-telefone-field')),
          '(11) 98888-7777',
        );
        await tester.enterText(
          find.byKey(const Key('cadastro-email-field')),
          'joao@investidor.com',
        );
        await tester.enterText(
          find.byKey(const Key('cadastro-senha-field')),
          'senha1234',
        );
        await tester.enterText(
          find.byKey(const Key('cadastro-confirmar-senha-field')),
          'senha1234',
        );

        await tester.ensureVisible(
          find.byKey(const Key('cadastro-submit-button')),
        );
        await tester.tap(find.byKey(const Key('cadastro-submit-button')));
        await tester.pumpAndSettle();

        expect(captured, {
          'email': 'joao@investidor.com',
          'password': 'senha1234',
          'nome': 'João Investidor',
          'construtoraId': 'const-99',
          'cpf': '12345678901',
          'telefone': '(11) 98888-7777',
        });
        expect(router.state.uri.path, InvestidorPaths.aguardando);
        expect(find.text('Tela Aguardando'), findsOneWidget);
      },
    );

    testWidgets('link "Já tenho conta? Entrar" navega para /login', (
      tester,
    ) async {
      final router = GoRouter(
        initialLocation: InvestidorPaths.cadastro,
        routes: [
          GoRoute(
            path: InvestidorPaths.cadastro,
            builder: (context, state) => const InvestidorCadastroScreen(),
          ),
          GoRoute(
            path: '/login',
            builder: (context, state) => const Scaffold(body: Text('Tela Login')),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            construtorasPublicasProvider.overrideWith(
              (ref) async => const [
                ConstrutoraPublica(id: 'c1', nome: 'Construtora Horizonte'),
              ],
            ),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('cadastro-login-link')),
      );
      await tester.tap(find.byKey(const Key('cadastro-login-link')));
      await tester.pumpAndSettle();

      expect(router.state.uri.path, '/login');
      expect(find.text('Tela Login'), findsOneWidget);
    });

    testWidgets(
      'caminho real de produção cria docs em users e investidores no FakeFirebaseFirestore via createAuthUser',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        await firestore.collection('construtoras').doc('const-prod').set({
          'id': 'const-prod',
          'name': 'Construtora Teste',
          'isActive': true,
        });

        final router = GoRouter(
          initialLocation: InvestidorPaths.cadastro,
          routes: [
            GoRoute(
              path: InvestidorPaths.cadastro,
              builder: (context, state) => InvestidorCadastroScreen(
                createAuthUser: (email, password) async => 'uid-prod-1',
              ),
            ),
            GoRoute(
              path: InvestidorPaths.aguardando,
              builder: (context, state) =>
                  const Scaffold(body: Text('Tela Aguardando Produção')),
            ),
            GoRoute(
              path: '/login',
              builder: (context, state) => const Scaffold(body: Text('Login')),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              userRepositoryProvider.overrideWithValue(
                UserRepository(firestore),
              ),
              investidorRepositoryProvider.overrideWithValue(
                InvestidorRepository(firestore),
              ),
              construtorasPublicasProvider.overrideWith(
                (ref) async => const [
                  ConstrutoraPublica(
                    id: 'const-prod',
                    nome: 'Construtora Teste',
                  ),
                ],
              ),
            ],
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('investidor-construtora-dropdown')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Construtora Teste').last);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('cadastro-nome-field')),
          'Maria Produção',
        );
        await tester.enterText(
          find.byKey(const Key('cadastro-cpf-field')),
          '987.654.321-00',
        );
        await tester.enterText(
          find.byKey(const Key('cadastro-telefone-field')),
          '(11) 97777-6666',
        );
        await tester.enterText(
          find.byKey(const Key('cadastro-email-field')),
          'Maria@Prod.com',
        );
        await tester.enterText(
          find.byKey(const Key('cadastro-senha-field')),
          'senhaSegura123',
        );
        await tester.enterText(
          find.byKey(const Key('cadastro-confirmar-senha-field')),
          'senhaSegura123',
        );

        await tester.ensureVisible(
          find.byKey(const Key('cadastro-submit-button')),
        );
        await tester.tap(find.byKey(const Key('cadastro-submit-button')));
        await tester.pumpAndSettle();

        expect(router.state.uri.path, InvestidorPaths.aguardando);
        expect(find.text('Tela Aguardando Produção'), findsOneWidget);

        final userDoc =
            await firestore.collection('users').doc('uid-prod-1').get();
        expect(userDoc.exists, isTrue);
        expect(userDoc.data()?['email'], 'maria@prod.com');
        expect(userDoc.data()?['displayName'], 'Maria Produção');
        expect(userDoc.data()?['globalRole'], 'investidor');

        final invDoc =
            await firestore.collection('investidores').doc('uid-prod-1').get();
        expect(invDoc.exists, isTrue);
        expect(invDoc.data()?['construtora_id'], 'const-prod');
        expect(invDoc.data()?['cpf'], '98765432100');
        expect(invDoc.data()?['status_aprovacao'], 'pendente');
      },
    );

    testWidgets(
      'aciona rollbackAuthUser, exibe erro e reseta _isSubmitting quando criarPerfilInvestidor falha',
      (tester) async {
        final firestore = FakeFirebaseFirestore();
        var createAuthCalls = 0;
        var rollbackCalls = 0;

        final router = GoRouter(
          initialLocation: InvestidorPaths.cadastro,
          routes: [
            GoRoute(
              path: InvestidorPaths.cadastro,
              builder: (context, state) => InvestidorCadastroScreen(
                createAuthUser: (email, password) async {
                  createAuthCalls++;
                  return 'uid-rollback-$createAuthCalls';
                },
                rollbackAuthUser: () async {
                  rollbackCalls++;
                },
              ),
            ),
            GoRoute(
              path: InvestidorPaths.aguardando,
              builder: (context, state) =>
                  const Scaffold(body: Text('Aguardando')),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              userRepositoryProvider.overrideWithValue(
                UserRepository(firestore),
              ),
              investidorRepositoryProvider.overrideWithValue(
                _FailingInvestidorRepository(firestore),
              ),
              construtorasPublicasProvider.overrideWith(
                (ref) async => const [
                  ConstrutoraPublica(
                    id: 'const-1',
                    nome: 'Construtora Horizonte',
                  ),
                ],
              ),
            ],
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('investidor-construtora-dropdown')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Construtora Horizonte').last);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('cadastro-nome-field')),
          'Carlos Falha',
        );
        await tester.enterText(
          find.byKey(const Key('cadastro-cpf-field')),
          '12345678901',
        );
        await tester.enterText(
          find.byKey(const Key('cadastro-telefone-field')),
          '11999998888',
        );
        await tester.enterText(
          find.byKey(const Key('cadastro-email-field')),
          'carlos@falha.com',
        );
        await tester.enterText(
          find.byKey(const Key('cadastro-senha-field')),
          'senha1234',
        );
        await tester.enterText(
          find.byKey(const Key('cadastro-confirmar-senha-field')),
          'senha1234',
        );

        final submitFinder = find.byKey(const Key('cadastro-submit-button'));
        await tester.ensureVisible(submitFinder);
        await tester.tap(submitFinder);
        await tester.pumpAndSettle();

        expect(createAuthCalls, 1);
        expect(rollbackCalls, 1);
        expect(router.state.uri.path, InvestidorPaths.cadastro);
        expect(find.text('Falha simulada ao criar perfil'), findsOneWidget);

        // Botão deve estar reabilitado (_isSubmitting == false), permitindo nova tentativa
        final button = tester.widget<ElevatedButton>(submitFinder);
        expect(button.onPressed, isNotNull);

        await tester.tap(submitFinder);
        await tester.pumpAndSettle();
        expect(createAuthCalls, 2);
        expect(rollbackCalls, 2);
      },
    );

    testWidgets(
      'seleciona construtora pelo nome no dropdown e envia construtoraId correspondente',
      (tester) async {
        Map<String, String>? captured;
        final router = GoRouter(
          initialLocation: InvestidorPaths.cadastro,
          routes: [
            GoRoute(
              path: InvestidorPaths.cadastro,
              builder: (context, state) => InvestidorCadastroScreen(
                onRegister: ({
                  required email,
                  required password,
                  required nome,
                  required construtoraId,
                  required cpf,
                  required telefone,
                }) async {
                  captured = {
                    'email': email,
                    'password': password,
                    'nome': nome,
                    'construtoraId': construtoraId,
                    'cpf': cpf,
                    'telefone': telefone,
                  };
                  return 'uid-dropdown';
                },
              ),
            ),
            GoRoute(
              path: InvestidorPaths.aguardando,
              builder: (context, state) =>
                  const Scaffold(body: Text('Aguardando')),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              construtorasPublicasProvider.overrideWith(
                (ref) async => const [
                  ConstrutoraPublica(id: 'c1', nome: 'Construtora Horizonte'),
                  ConstrutoraPublica(id: 'c2', nome: 'Construtora Sul'),
                ],
              ),
            ],
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('investidor-construtora-dropdown')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Construtora Horizonte').last);
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('cadastro-nome-field')),
          'Marina Costa',
        );
        await tester.enterText(
          find.byKey(const Key('cadastro-cpf-field')),
          '12345678901',
        );
        await tester.enterText(
          find.byKey(const Key('cadastro-telefone-field')),
          '11999990000',
        );
        await tester.enterText(
          find.byKey(const Key('cadastro-email-field')),
          'marina@teste.com',
        );
        await tester.enterText(
          find.byKey(const Key('cadastro-senha-field')),
          'senha1234',
        );
        await tester.enterText(
          find.byKey(const Key('cadastro-confirmar-senha-field')),
          'senha1234',
        );

        await tester.ensureVisible(
          find.byKey(const Key('cadastro-submit-button')),
        );
        await tester.tap(find.byKey(const Key('cadastro-submit-button')));
        await tester.pumpAndSettle();

        expect(captured?['construtoraId'], 'c1');
        expect(router.state.uri.path, InvestidorPaths.aguardando);
      },
    );

    testWidgets(
      'estado de erro em construtorasPublicasProvider exibe Tentar novamente e permite código manual',
      (tester) async {
        var fetchCalls = 0;
        Map<String, String>? captured;
        final router = GoRouter(
          initialLocation: InvestidorPaths.cadastro,
          routes: [
            GoRoute(
              path: InvestidorPaths.cadastro,
              builder: (context, state) => InvestidorCadastroScreen(
                onRegister: ({
                  required email,
                  required password,
                  required nome,
                  required construtoraId,
                  required cpf,
                  required telefone,
                }) async {
                  captured = {'construtoraId': construtoraId};
                  return 'uid-manual';
                },
              ),
            ),
            GoRoute(
              path: InvestidorPaths.aguardando,
              builder: (context, state) =>
                  const Scaffold(body: Text('Aguardando')),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              construtorasPublicasProvider.overrideWith((ref) async {
                fetchCalls++;
                throw Exception('Erro ao listar construtoras');
              }),
            ],
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Não foi possível carregar a lista de construtoras.'),
          findsOneWidget,
        );
        expect(find.text('Tentar novamente'), findsOneWidget);
        final callsBeforeRetry = fetchCalls;
        expect(callsBeforeRetry, greaterThanOrEqualTo(1));

        await tester.tap(find.text('Tentar novamente'));
        await tester.pumpAndSettle();
        expect(fetchCalls, greaterThan(callsBeforeRetry));

        await tester.tap(
          find.byKey(const Key('btn-construtora-codigo-manual')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('cadastro-construtora-field')),
          findsOneWidget,
        );
        expect(find.text('Voltar para seleção por nome'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('cadastro-construtora-field')),
          'c-manual-1',
        );
        await tester.enterText(
          find.byKey(const Key('cadastro-nome-field')),
          'Rafael Manual',
        );
        await tester.enterText(
          find.byKey(const Key('cadastro-cpf-field')),
          '12345678901',
        );
        await tester.enterText(
          find.byKey(const Key('cadastro-telefone-field')),
          '11999991111',
        );
        await tester.enterText(
          find.byKey(const Key('cadastro-email-field')),
          'rafael@teste.com',
        );
        await tester.enterText(
          find.byKey(const Key('cadastro-senha-field')),
          'senha1234',
        );
        await tester.enterText(
          find.byKey(const Key('cadastro-confirmar-senha-field')),
          'senha1234',
        );

        await tester.ensureVisible(
          find.byKey(const Key('cadastro-submit-button')),
        );
        await tester.tap(find.byKey(const Key('cadastro-submit-button')));
        await tester.pumpAndSettle();

        expect(captured?['construtoraId'], 'c-manual-1');
        expect(router.state.uri.path, InvestidorPaths.aguardando);
      },
    );

    testWidgets(
      'acesso via link de convite com initialConstrutoraId exibe nome da construtora sem campo editável',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              construtorasPublicasProvider.overrideWith(
                (ref) async => const [
                  ConstrutoraPublica(id: 'c1', nome: 'Construtora Horizonte'),
                ],
              ),
            ],
            child: const MaterialApp(
              home: InvestidorCadastroScreen(initialConstrutoraId: 'c1'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('investidor-construtora-banner')),
          findsOneWidget,
        );
        expect(
          find.text('Construtora selecionada: Construtora Horizonte'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('cadastro-construtora-field')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('investidor-construtora-dropdown')),
          findsNothing,
        );
      },
    );
  });

  group('InvestidorAguardandoScreen', () {
    testWidgets(
      'exibe estado pendente com dados do perfil, invalida provider e faz signOut',
      (tester) async {
        final spyAuth = _SpyAuthRepository();
        var profileReads = 0;
        final profile = _buildProfile(status: StatusAprovacao.pendente);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(spyAuth),
              currentInvestidorProfileProvider.overrideWith((ref) {
                profileReads++;
                return Stream.value(profile);
              }),
            ],
            child: const MaterialApp(home: InvestidorAguardandoScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Cadastro em análise — sua conta aguarda aprovação da construtora',
          ),
          findsOneWidget,
        );
        expect(find.text('Carlos Investidor'), findsOneWidget);
        expect(find.text('carlos@investidor.com'), findsOneWidget);
        expect(find.text('12345678901'), findsOneWidget);
        expect(find.text('const-1'), findsOneWidget);

        expect(profileReads, 1);
        await tester.ensureVisible(
          find.byKey(const Key('aguardando-verificar-button')),
        );
        await tester.tap(find.byKey(const Key('aguardando-verificar-button')));
        await tester.pumpAndSettle();
        expect(profileReads, 2);

        await tester.ensureVisible(
          find.byKey(const Key('aguardando-sair-button')),
        );
        await tester.tap(find.byKey(const Key('aguardando-sair-button')));
        await tester.pumpAndSettle();
        expect(spyAuth.signOutCalls, 1);
      },
    );

    testWidgets('exibe mensagem específica para status bloqueado', (
      tester,
    ) async {
      final spyAuth = _SpyAuthRepository();
      final profile = _buildProfile(status: StatusAprovacao.bloqueado);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(spyAuth),
            currentInvestidorProfileProvider.overrideWith(
              (ref) => Stream.value(profile),
            ),
          ],
          child: const MaterialApp(home: InvestidorAguardandoScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Acesso bloqueado — entre em contato com a administração'),
        findsOneWidget,
      );
      expect(find.text('Carlos Investidor'), findsOneWidget);
    });
  });

  group('routerProvider Guard (STORY-1.2)', () {
    Future<GoRouter> pumpAppRouter(
      WidgetTester tester, {
      required User? user,
      required InvestidorProfile? investidorProfile,
      bool isDev = false,
    }) async {
      final spyAuth = _SpyAuthRepository();
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(spyAuth),
          authStateChangesProvider.overrideWithValue(AsyncValue.data(user)),
          trustedDevProvider.overrideWithValue(AsyncValue.data(isDev)),
          currentInvestidorProfileProvider.overrideWithValue(
            AsyncValue.data(investidorProfile),
          ),
          currentAppUserProvider.overrideWithValue(const AsyncValue.data(null)),
          unreadNotificationsCountProvider.overrideWithValue(0),
          syncQueueStreamProvider.overrideWith((ref) => Stream.value(const [])),
          meusAportesProvider.overrideWith((ref) => Stream.value(const [])),
          userConstrutorasProvider.overrideWith((ref) async => <Construtora>[]),
          construtorasPublicasProvider.overrideWith(
            (ref) async => const [
              ConstrutoraPublica(id: 'c1', nome: 'Construtora Horizonte'),
            ],
          ),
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
      'usuário deslogado acessa /investidor/cadastro e é redirecionado de / para /login',
      (tester) async {
        final router = await pumpAppRouter(
          tester,
          user: null,
          investidorProfile: null,
        );

        expect(router.state.uri.path, '/login');
        expect(find.text('Sou investidor? Criar conta'), findsOneWidget);

        router.go('${InvestidorPaths.cadastro}?construtoraId=c42');
        await tester.pumpAndSettle();
        expect(router.state.uri.path, InvestidorPaths.cadastro);
        expect(find.byType(InvestidorCadastroScreen), findsOneWidget);

        router.go(InvestidorPaths.dashboard);
        await tester.pumpAndSettle();
        expect(router.state.uri.path, '/login');

        // Navegação pelo botão "Sou investidor? Criar conta" no LoginScreen
        await tester.ensureVisible(find.text('Sou investidor? Criar conta'));
        await tester.tap(find.text('Sou investidor? Criar conta'));
        await tester.pumpAndSettle();
        expect(router.state.uri.path, InvestidorPaths.cadastro);
        expect(find.byType(InvestidorCadastroScreen), findsOneWidget);
      },
    );

    testWidgets(
      'investidor pendente é redirecionado de / e /investidor/dashboard para /investidor/aguardando-aprovacao',
      (tester) async {
        final router = await pumpAppRouter(
          tester,
          user: _FakeUser('inv-1', 'Carlos', 'carlos@investidor.com'),
          investidorProfile: _buildProfile(status: StatusAprovacao.pendente),
        );

        expect(router.state.uri.path, InvestidorPaths.aguardando);
        expect(find.byType(InvestidorAguardandoScreen), findsOneWidget);

        router.go(InvestidorPaths.dashboard);
        await tester.pumpAndSettle();
        expect(router.state.uri.path, InvestidorPaths.aguardando);

        router.go('/construtoras/c1/loteamentos');
        await tester.pumpAndSettle();
        expect(router.state.uri.path, InvestidorPaths.aguardando);
      },
    );

    testWidgets(
      'investidor bloqueado permanece retido em /investidor/aguardando-aprovacao',
      (tester) async {
        final router = await pumpAppRouter(
          tester,
          user: _FakeUser('inv-1', 'Carlos', 'carlos@investidor.com'),
          investidorProfile: _buildProfile(status: StatusAprovacao.bloqueado),
        );

        expect(router.state.uri.path, InvestidorPaths.aguardando);
        expect(
          find.text('Acesso bloqueado — entre em contato com a administração'),
          findsOneWidget,
        );

        router.go(InvestidorPaths.dashboard);
        await tester.pumpAndSettle();
        expect(router.state.uri.path, InvestidorPaths.aguardando);
      },
    );

    testWidgets(
      'investidor aprovado é redirecionado de /login, /investidor/aguardando-aprovacao, / e /construtoras para /investidor/dashboard',
      (tester) async {
        final router = await pumpAppRouter(
          tester,
          user: _FakeUser('inv-1', 'Carlos', 'carlos@investidor.com'),
          investidorProfile: _buildProfile(status: StatusAprovacao.aprovado),
        );

        expect(router.state.uri.path, InvestidorPaths.dashboard);
        expect(find.byType(InvestidorDashboardScreen), findsOneWidget);
        expect(find.text('Meu Portal'), findsOneWidget);

        for (final rota in [
          '/login',
          InvestidorPaths.aguardando,
          InvestidorPaths.cadastro,
          '/',
          '/construtoras/c1/loteamentos',
          '/admin/investidores',
          '/dev',
        ]) {
          router.go(rota);
          await tester.pumpAndSettle();
          expect(
            router.state.uri.path,
            InvestidorPaths.dashboard,
            reason: 'Rota $rota deveria redirecionar para dashboard',
          );
        }
      },
    );

    testWidgets(
      'routerProvider reativo: pendente -> aprovado redireciona e atualizar perfil em /investidor/perfil preserva a rota',
      (tester) async {
        final spyAuth = _SpyAuthRepository();
        final profileController =
            StreamController<InvestidorProfile?>.broadcast();
        addTearDown(profileController.close);

        final container = ProviderContainer(
          overrides: [
            authRepositoryProvider.overrideWithValue(spyAuth),
            authStateChangesProvider.overrideWithValue(
              AsyncValue.data(
                _FakeUser('inv-1', 'Carlos', 'carlos@investidor.com'),
              ),
            ),
            trustedDevProvider.overrideWithValue(const AsyncValue.data(false)),
            currentInvestidorProfileProvider.overrideWith(
              (ref) => profileController.stream,
            ),
            currentAppUserProvider.overrideWithValue(
              const AsyncValue.data(null),
            ),
            unreadNotificationsCountProvider.overrideWithValue(0),
            syncQueueStreamProvider.overrideWith(
              (ref) => Stream.value(const []),
            ),
            meusAportesProvider.overrideWith((ref) => Stream.value(const [])),
            userConstrutorasProvider.overrideWith(
              (ref) async => <Construtora>[],
            ),
            construtorasPublicasProvider.overrideWith(
              (ref) async => const [
                ConstrutoraPublica(id: 'c1', nome: 'Construtora Horizonte'),
              ],
            ),
          ],
        );
        addTearDown(container.dispose);

        late GoRouter router;
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: Consumer(
              builder: (context, ref, _) {
                router = ref.watch(routerProvider);
                return MaterialApp.router(routerConfig: router);
              },
            ),
          ),
        );

        // Enquanto stream não emitiu (AsyncLoading), não redireciona prematuramente
        await tester.pump();
        expect(router.state.uri.path, '/');

        // Emite perfil pendente -> redireciona para aguardando-aprovacao
        profileController.add(_buildProfile(status: StatusAprovacao.pendente));
        await tester.pumpAndSettle();
        expect(router.state.uri.path, InvestidorPaths.aguardando);

        // Emite perfil aprovado -> redireciona automaticamente para dashboard
        profileController.add(_buildProfile(status: StatusAprovacao.aprovado));
        await tester.pumpAndSettle();
        expect(router.state.uri.path, InvestidorPaths.dashboard);

        // Navega para /investidor/perfil e atualiza o perfil -> deve preservar a rota
        router.go(InvestidorPaths.perfil);
        await tester.pumpAndSettle();
        expect(router.state.uri.path, InvestidorPaths.perfil);
        expect(find.byType(InvestidorPerfilScreen), findsOneWidget);

        profileController.add(
          _buildProfile(
            status: StatusAprovacao.aprovado,
            nome: 'Carlos Atualizado',
          ),
        );
        await tester.pumpAndSettle();
        expect(router.state.uri.path, InvestidorPaths.perfil);
        expect(find.byType(InvestidorPerfilScreen), findsOneWidget);
      },
    );

    testWidgets('isDev: true não fica preso no portal do investidor', (
      tester,
    ) async {
      final router = await pumpAppRouter(
        tester,
        user: _FakeUser('dev-1', 'Dev', 'dev@sigo.com'),
        investidorProfile: _buildProfile(
          uid: 'dev-1',
          status: StatusAprovacao.pendente,
        ),
        isDev: true,
      );

      expect(router.state.uri.path, '/');

      router.go('/construtoras/c1/loteamentos');
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/construtoras/c1/loteamentos');
    });

    testWidgets(
      'AsyncError real em currentInvestidorProfileProvider falha fechado para /investidor/aguardando-aprovacao',
      (tester) async {
        final spyAuth = _SpyAuthRepository();
        final container = ProviderContainer(
          overrides: [
            authRepositoryProvider.overrideWithValue(spyAuth),
            authStateChangesProvider.overrideWithValue(
              AsyncValue.data(
                _FakeUser('inv-err', 'Erro', 'erro@investidor.com'),
              ),
            ),
            trustedDevProvider.overrideWithValue(const AsyncValue.data(false)),
            currentInvestidorProfileProvider.overrideWithValue(
              AsyncValue<InvestidorProfile?>.error(
                Exception('firestore unavailable'),
                StackTrace.current,
              ),
            ),
            currentAppUserProvider.overrideWithValue(
              const AsyncValue.data(null),
            ),
            unreadNotificationsCountProvider.overrideWithValue(0),
            syncQueueStreamProvider.overrideWith(
              (ref) => Stream.value(const []),
            ),
            userConstrutorasProvider.overrideWith(
              (ref) async => <Construtora>[],
            ),
            construtorasPublicasProvider.overrideWith(
              (ref) async => const [
                ConstrutoraPublica(id: 'c1', nome: 'Construtora Horizonte'),
              ],
            ),
          ],
        );
        addTearDown(container.dispose);

        late GoRouter router;
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: Consumer(
              builder: (context, ref, _) {
                router = ref.watch(routerProvider);
                return MaterialApp.router(routerConfig: router);
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(router.state.uri.path, InvestidorPaths.aguardando);

        router.go('/construtoras/c1/loteamentos');
        await tester.pumpAndSettle();
        expect(router.state.uri.path, InvestidorPaths.aguardando);

        router.go('/login');
        await tester.pumpAndSettle();
        expect(router.state.uri.path, InvestidorPaths.aguardando);
      },
    );

    testWidgets(
      'globalRole == investidor sem doc investidores/{uid} redireciona para aguardando e permite cadastro',
      (tester) async {
        final spyAuth = _SpyAuthRepository();
        final appUser = AppUser(
          id: 'inv-no-doc',
          email: 'inv@sigo.com',
          displayName: 'Sem Doc',
          globalRole: 'investidor',
        );

        final container = ProviderContainer(
          overrides: [
            authRepositoryProvider.overrideWithValue(spyAuth),
            authStateChangesProvider.overrideWithValue(
              AsyncValue.data(_FakeUser('inv-no-doc', 'Sem Doc', 'inv@sigo.com')),
            ),
            trustedDevProvider.overrideWithValue(const AsyncValue.data(false)),
            currentInvestidorProfileProvider.overrideWithValue(
              const AsyncValue.data(null),
            ),
            currentAppUserProvider.overrideWithValue(AsyncValue.data(appUser)),
            unreadNotificationsCountProvider.overrideWithValue(0),
            syncQueueStreamProvider.overrideWith(
              (ref) => Stream.value(const []),
            ),
            userConstrutorasProvider.overrideWith(
              (ref) async => <Construtora>[],
            ),
            construtorasPublicasProvider.overrideWith(
              (ref) async => const [
                ConstrutoraPublica(id: 'c1', nome: 'Construtora Horizonte'),
              ],
            ),
          ],
        );
        addTearDown(container.dispose);

        late GoRouter router;
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: Consumer(
              builder: (context, ref, _) {
                router = ref.watch(routerProvider);
                return MaterialApp.router(routerConfig: router);
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(router.state.uri.path, InvestidorPaths.aguardando);

        router.go('/construtoras/c1/loteamentos');
        await tester.pumpAndSettle();
        expect(router.state.uri.path, InvestidorPaths.aguardando);

        // Permite permanecer em /investidor/cadastro para concluir onboarding
        router.go(InvestidorPaths.cadastro);
        await tester.pumpAndSettle();
        expect(router.state.uri.path, InvestidorPaths.cadastro);
      },
    );

    testWidgets(
      '/admin/investidores redireciona para /construtoras/:cId/investidores com construtoraId ou para / sem parâmetro',
      (tester) async {
        final router = await pumpAppRouter(
          tester,
          user: _FakeUser('adm-1', 'Admin', 'adm@construtora.com'),
          investidorProfile: null,
        );

        router.go('${InvestidorPaths.adminInvestidores}?construtoraId=c1');
        await tester.pumpAndSettle();
        expect(router.state.uri.path, '/construtoras/c1/investidores');

        router.go(InvestidorPaths.adminInvestidores);
        await tester.pumpAndSettle();
        expect(router.state.uri.path, '/');
      },
    );
  });
}
