import 'dart:async';

import 'package:app/src/features/authentication/data/auth_repository.dart';
import 'package:app/src/features/authentication/data/user_repository.dart';
import 'package:app/src/features/authentication/presentation/login_screen.dart';
import 'package:app/src/features/construtoras/domain/construtora.dart';
import 'package:app/src/features/construtoras/presentation/user_construtoras_provider.dart';
import 'package:app/src/features/investidor/application/investidor_providers.dart';
import 'package:app/src/features/investidor/domain/investidor_models.dart';
import 'package:app/src/features/notifications/data/notifications_repository.dart';
import 'package:app/src/routing/app_router.dart';
import 'package:app/src/sync/sync_indicator.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _FakeUser extends Fake implements User {
  @override
  final String uid;

  @override
  final String? email;

  @override
  final String? displayName;

  _FakeUser({
    required this.uid,
    this.email,
    this.displayName,
  });
}

class _FakeUserCredential extends Fake implements UserCredential {}

class _FakeFirebaseAuth extends Fake implements FirebaseAuth {
  User? _currentUser;
  final StreamController<User?> _authController =
      StreamController<User?>.broadcast();

  Future<UserCredential> Function(String email, String password)? onSignIn;
  Future<void> Function(String email)? onSendPasswordResetEmail;

  final List<String> resetEmailsSent = [];

  _FakeFirebaseAuth({User? initialUser}) : _currentUser = initialUser;

  @override
  User? get currentUser => _currentUser;

  @override
  Stream<User?> authStateChanges() {
    return Stream<User?>.multi((controller) {
      controller.add(_currentUser);
      final sub = _authController.stream.listen(
        controller.add,
        onError: controller.addError,
      );
      controller.onCancel = sub.cancel;
    });
  }

  void emitUser(User? user) {
    _currentUser = user;
    _authController.add(user);
  }

  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    if (onSignIn != null) {
      return onSignIn!(email, password);
    }
    return _FakeUserCredential();
  }

  @override
  Future<void> sendPasswordResetEmail({
    required String email,
    ActionCodeSettings? actionCodeSettings,
  }) async {
    resetEmailsSent.add(email);
    if (onSendPasswordResetEmail != null) {
      return onSendPasswordResetEmail!(email);
    }
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _authController.add(null);
  }

  Future<void> dispose() async {
    await _authController.close();
  }
}

void main() {
  group('AuthRepository.sendPasswordResetEmail', () {
    test('normaliza e-mail válido e envia solicitação ao FirebaseAuth', () async {
      final fakeAuth = _FakeFirebaseAuth();
      addTearDown(fakeAuth.dispose);
      final repo = AuthRepository(fakeAuth);

      await repo.sendPasswordResetEmail('  investidor@sigo.com.br  ');

      expect(fakeAuth.resetEmailsSent, ['investidor@sigo.com.br']);
    });

    test('lança E-mail inválido sem chamar FirebaseAuth para entradas vazias ou malformadas',
        () async {
      final fakeAuth = _FakeFirebaseAuth();
      addTearDown(fakeAuth.dispose);
      final repo = AuthRepository(fakeAuth);

      for (final invalid in ['', '   ', 'sem-arroba', 'a@b']) {
        await expectLater(
          () => repo.sendPasswordResetEmail(invalid),
          throwsA(
            predicate((e) => e.toString().contains('E-mail inválido.')),
          ),
        );
      }

      expect(fakeAuth.resetEmailsSent, isEmpty);
    });

    test('trata user-not-found silenciosamente para evitar enumeração de contas',
        () async {
      final fakeAuth = _FakeFirebaseAuth()
        ..onSendPasswordResetEmail = (_) async {
          throw FirebaseAuthException(code: 'user-not-found');
        };
      addTearDown(fakeAuth.dispose);
      final repo = AuthRepository(fakeAuth);

      await repo.sendPasswordResetEmail('naoexiste@sigo.com.br');

      expect(fakeAuth.resetEmailsSent, ['naoexiste@sigo.com.br']);
    });

    test('traduz too-many-requests, network-request-failed e missing-email',
        () async {
      final fakeAuth = _FakeFirebaseAuth();
      addTearDown(fakeAuth.dispose);
      final repo = AuthRepository(fakeAuth);

      fakeAuth.onSendPasswordResetEmail = (_) async {
        throw FirebaseAuthException(code: 'too-many-requests');
      };
      await expectLater(
        () => repo.sendPasswordResetEmail('user@sigo.com.br'),
        throwsA(
          predicate((e) => e.toString().contains('Muitas tentativas.')),
        ),
      );

      fakeAuth.onSendPasswordResetEmail = (_) async {
        throw FirebaseAuthException(code: 'network-request-failed');
      };
      await expectLater(
        () => repo.sendPasswordResetEmail('user@sigo.com.br'),
        throwsA(
          predicate((e) => e.toString().contains('Sem conexão.')),
        ),
      );

      fakeAuth.onSendPasswordResetEmail = (_) async {
        throw FirebaseAuthException(code: 'missing-email');
      };
      await expectLater(
        () => repo.sendPasswordResetEmail('user@sigo.com.br'),
        throwsA(
          predicate((e) => e.toString().contains('Informe seu e-mail.')),
        ),
      );
    });
  });

  group('LoginScreen — regressão de erro no login bem-sucedido', () {
    testWidgets(
      'não reexibe SnackBar de erro durante loading ou após sucesso depois de uma falha anterior',
      (tester) async {
        final fakeAuth = _FakeFirebaseAuth();
        addTearDown(fakeAuth.dispose);
        final repo = AuthRepository(fakeAuth);

        var attempt = 0;
        final secondAttemptCompleter = Completer<UserCredential>();

        fakeAuth.onSignIn = (email, password) {
          attempt++;
          if (attempt == 1) {
            return Future<UserCredential>.error(
              FirebaseAuthException(code: 'invalid-credential'),
            );
          }
          return secondAttemptCompleter.future;
        };

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(repo),
            ],
            child: const MaterialApp(home: LoginScreen()),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextFormField).first,
          'teste@sigo.com.br',
        );
        await tester.enterText(
          find.byType(TextFormField).last,
          'SenhaErrada1',
        );

        // 1ª tentativa falha
        await tester.tap(find.byKey(const Key('login-submit-button')));
        await tester.pump();
        await tester.pump();

        expect(find.text('E-mail ou senha incorretos.'), findsOneWidget);
        expect(
          find.textContaining('Exception: '),
          findsNothing,
        );

        // 2ª tentativa com credenciais corretas inicia (AsyncLoading)
        await tester.enterText(
          find.byType(TextFormField).last,
          'SenhaCorreta@123',
        );
        await tester.tap(find.byKey(const Key('login-submit-button')));
        await tester.pump();

        // O SnackBar de erro anterior foi limpo e não voltou no AsyncLoading
        expect(find.text('E-mail ou senha incorretos.'), findsNothing);

        // 2ª tentativa conclui com sucesso
        secondAttemptCompleter.complete(_FakeUserCredential());
        await tester.pumpAndSettle();

        expect(find.text('E-mail ou senha incorretos.'), findsNothing);
        expect(find.byType(SnackBar), findsNothing);
      },
    );

    testWidgets(
      'redirecionamento imediato do GoRouter ao autenticar não lança exceção nem deixa SnackBar de erro',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final fakeAuth = _FakeFirebaseAuth();
        addTearDown(fakeAuth.dispose);
        final repo = AuthRepository(fakeAuth);

        var attempt = 0;
        fakeAuth.onSignIn = (email, password) async {
          attempt++;
          if (attempt == 1) {
            throw FirebaseAuthException(code: 'invalid-credential');
          }
          final user = _FakeUser(
            uid: 'inv-1',
            email: email,
            displayName: 'Investidor Teste',
          );
          fakeAuth.emitUser(user);
          return _FakeUserCredential();
        };

        final now = DateTime(2026, 6, 1);
        final profile = InvestidorProfile(
          uid: 'inv-1',
          nome: 'Investidor Teste',
          email: 'inv@sigo.com.br',
          cpf: '12345678901',
          telefone: '11999998888',
          statusAprovacao: StatusAprovacao.aprovado,
          construtoraId: 'const-1',
          createdAt: now,
          updatedAt: now,
        );

        final container = ProviderContainer(
          overrides: [
            authRepositoryProvider.overrideWithValue(repo),
            trustedDevProvider.overrideWithValue(const AsyncValue.data(false)),
            currentInvestidorProfileProvider.overrideWith(
              (ref) {
                final user = ref.watch(authStateChangesProvider).value;
                return Stream.value(user == null ? null : profile);
              },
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
            construtorasPublicasProvider.overrideWith((ref) async => const []),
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

        expect(find.byType(LoginScreen), findsOneWidget);

        await tester.enterText(
          find.byType(TextFormField).first,
          'inv@sigo.com.br',
        );
        await tester.enterText(find.byType(TextFormField).last, 'Errada@1');
        await tester.tap(find.byKey(const Key('login-submit-button')));
        await tester.pump();
        await tester.pump();

        expect(find.text('E-mail ou senha incorretos.'), findsOneWidget);

        await tester.enterText(find.byType(TextFormField).last, 'Correta@123');
        await tester.tap(find.byKey(const Key('login-submit-button')));
        await tester.pumpAndSettle();

        expect(attempt, 2);
        expect(tester.takeException(), isNull);
        expect(router.state.uri.path, '/investidor/dashboard');
        expect(find.byType(LoginScreen), findsNothing);
        expect(find.text('E-mail ou senha incorretos.'), findsNothing);
        expect(find.byType(SnackBar), findsNothing);
      },
    );

    testWidgets(
      'estado do LoginController é limpo via autoDispose ao desmontar e remontar LoginScreen',
      (tester) async {
        final fakeAuth = _FakeFirebaseAuth();
        addTearDown(fakeAuth.dispose);
        final repo = AuthRepository(fakeAuth);

        var shouldFail = true;
        fakeAuth.onSignIn = (email, password) async {
          if (shouldFail) {
            throw FirebaseAuthException(code: 'wrong-password');
          }
          return _FakeUserCredential();
        };

        final showLogin = ValueNotifier<bool>(true);
        addTearDown(showLogin.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(repo),
            ],
            child: MaterialApp(
              home: ValueListenableBuilder<bool>(
                valueListenable: showLogin,
                builder: (context, visible, _) => visible
                    ? const LoginScreen()
                    : const Scaffold(body: Text('Outra tela')),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextFormField).first,
          'user@sigo.com.br',
        );
        await tester.enterText(find.byType(TextFormField).last, 'errada');
        await tester.tap(find.byKey(const Key('login-submit-button')));
        await tester.pump();
        await tester.pump();
        expect(find.text('E-mail ou senha incorretos.'), findsOneWidget);

        // Desmonta LoginScreen (ex.: navegação/logout) e aguarda o tempo do SnackBar expirar
        showLogin.value = false;
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();

        // Remonta LoginScreen em um novo ciclo de login
        shouldFail = false;
        showLogin.value = true;
        await tester.pumpAndSettle();

        expect(find.text('E-mail ou senha incorretos.'), findsNothing);

        await tester.enterText(
          find.byType(TextFormField).first,
          'user@sigo.com.br',
        );
        await tester.enterText(find.byType(TextFormField).last, 'correta123');
        await tester.tap(find.byKey(const Key('login-submit-button')));
        await tester.pumpAndSettle();

        expect(find.text('E-mail ou senha incorretos.'), findsNothing);
        expect(find.byType(SnackBar), findsNothing);
      },
    );
  });

  group('LoginScreen — recuperação de senha', () {
    testWidgets(
      'exibe botão Esqueci minha senha em ambos os modos no desktop e mobile sem overflow',
      (tester) async {
        // Desktop 1280x800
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
        expect(
          find.byKey(const Key('login-forgot-password-button')),
          findsOneWidget,
        );
        expect(find.text('Esqueci minha senha'), findsOneWidget);

        // Alterna para Equipe / Construtora
        await tester.tap(find.byKey(const Key('login-mode-construtora')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('login-forgot-password-button')),
          findsOneWidget,
        );

        // Mobile 360x800
        tester.view.physicalSize = const Size(360, 800);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const Key('login-forgot-password-button')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'pré-preenche e-mail, valida entradas e exibe confirmação neutra ao enviar link',
      (tester) async {
        final fakeAuth = _FakeFirebaseAuth();
        addTearDown(fakeAuth.dispose);
        final repo = AuthRepository(fakeAuth);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(repo),
            ],
            child: const MaterialApp(home: LoginScreen()),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextFormField).first,
          'cliente@sigo.com.br',
        );

        await tester.tap(find.byKey(const Key('login-forgot-password-button')));
        await tester.pumpAndSettle();

        expect(find.text('Recuperar senha'), findsOneWidget);
        final resetField = tester.widget<TextFormField>(
          find.byKey(const Key('reset-password-email-field')),
        );
        expect(resetField.controller?.text, 'cliente@sigo.com.br');

        // Valida vazio e inválido sem chamar AuthRepository
        await tester.enterText(
          find.byKey(const Key('reset-password-email-field')),
          '',
        );
        await tester.tap(find.byKey(const Key('reset-password-submit-button')));
        await tester.pumpAndSettle();
        expect(find.text('Informe seu e-mail.'), findsOneWidget);
        expect(fakeAuth.resetEmailsSent, isEmpty);

        await tester.enterText(
          find.byKey(const Key('reset-password-email-field')),
          'invalido',
        );
        await tester.tap(find.byKey(const Key('reset-password-submit-button')));
        await tester.pumpAndSettle();
        expect(find.text('Informe um e-mail válido.'), findsOneWidget);
        expect(fakeAuth.resetEmailsSent, isEmpty);

        // Submete e-mail válido
        await tester.enterText(
          find.byKey(const Key('reset-password-email-field')),
          'cliente@sigo.com.br',
        );
        await tester.tap(find.byKey(const Key('reset-password-submit-button')));
        await tester.pumpAndSettle();

        expect(fakeAuth.resetEmailsSent, ['cliente@sigo.com.br']);
        expect(find.text('Recuperar senha'), findsNothing);
        expect(
          find.text(
            'Se existir uma conta cadastrada para este e-mail, enviaremos as instruções de recuperação de senha.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'mantém diálogo aberto e exibe erro traduzido inline quando sendPasswordResetEmail falha',
      (tester) async {
        final fakeAuth = _FakeFirebaseAuth()
          ..onSendPasswordResetEmail = (_) async {
            throw FirebaseAuthException(code: 'too-many-requests');
          };
        addTearDown(fakeAuth.dispose);
        final repo = AuthRepository(fakeAuth);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(repo),
            ],
            child: const MaterialApp(home: LoginScreen()),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('login-forgot-password-button')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('reset-password-email-field')),
          'cliente@sigo.com.br',
        );
        await tester.tap(find.byKey(const Key('reset-password-submit-button')));
        await tester.pumpAndSettle();

        expect(find.text('Recuperar senha'), findsOneWidget);
        expect(
          find.text(
            'Muitas tentativas. Aguarde alguns instantes e tente novamente.',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('Exception: '), findsNothing);
      },
    );
  });
}
