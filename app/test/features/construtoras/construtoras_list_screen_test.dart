import 'dart:async';
import 'dart:io';

import 'package:app/src/features/authentication/data/user_repository.dart';
import 'package:app/src/features/construtoras/domain/construtora.dart';
import 'package:app/src/features/construtoras/presentation/construtoras_list_screen.dart';
import 'package:app/src/features/construtoras/presentation/user_construtoras_provider.dart';
import 'package:flutter/material.dart';
import 'package:app/src/features/obras/presentation/current_permissions_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_test/flutter_test.dart';

// PNG 1x1 transparente válido (67 bytes).
const List<int> _kTransparentPng = <int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
  0x42, 0x60, 0x82,
];

class _FakeImageHttpOverrides extends HttpOverrides {
  static int Function(Uri url) statusResolver = (_) => HttpStatus.ok;
  static Future<void> Function()? beforeResponse;

  static void reset() {
    statusResolver = (_) => HttpStatus.ok;
    beforeResponse = null;
  }

  @override
  HttpClient createHttpClient(SecurityContext? context) => _FakeHttpClient();
}

class _FakeHttpClient implements HttpClient {
  @override
  bool autoUncompress = true;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    final hook = _FakeImageHttpOverrides.beforeResponse;
    if (hook != null) {
      await hook();
    }
    return _FakeHttpClientRequest(
      statusCode: _FakeImageHttpOverrides.statusResolver(url),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHttpClientRequest implements HttpClientRequest {
  final int statusCode;

  _FakeHttpClientRequest({required this.statusCode});

  @override
  final HttpHeaders headers = _FakeHttpHeaders();

  @override
  Future<HttpClientResponse> close() async =>
      _FakeHttpClientResponse(statusCode: statusCode);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHttpHeaders implements HttpHeaders {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  @override
  final int statusCode;

  _FakeHttpClientResponse({required this.statusCode});

  @override
  int get contentLength =>
      statusCode == HttpStatus.ok ? _kTransparentPng.length : 0;

  @override
  String get reasonPhrase => statusCode == HttpStatus.ok ? 'OK' : 'Not Found';

  @override
  bool get persistentConnection => false;

  @override
  bool get isRedirect => false;

  @override
  List<RedirectInfo> get redirects => const <RedirectInfo>[];

  @override
  HttpHeaders get headers => _FakeHttpHeaders();

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    final stream = statusCode == HttpStatus.ok
        ? Stream<List<int>>.value(_kTransparentPng)
        : const Stream<List<int>>.empty();
    return stream.listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Construtora _c(String id, {bool isActive = true, String? logoUrl}) =>
    Construtora(
      id: id,
      name: 'Construtora $id',
      logoUrl: logoUrl,
      createdAt: DateTime(2026, 1, 1),
      isActive: isActive,
    );

void main() {
  group('12.2 UI — Minhas Construtoras', () {
    testWidgets('imprime a lista fornecida pelo provider (sem inativas)', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trustedDevProvider.overrideWith((ref) => Stream.value(false)),
            userConstrutorasProvider.overrideWith((ref) async => [_c('Ativa')]),
          ],
          child: const MaterialApp(home: ConstrutorasListScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Construtora Ativa'), findsOneWidget);
      expect(find.text('Construtora Inativa'), findsNothing);
    });

    testWidgets('mostra estado vazio quando não há construtoras', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trustedDevProvider.overrideWith((ref) => Stream.value(false)),
            userConstrutorasProvider.overrideWith((ref) async => []),
          ],
          child: const MaterialApp(home: ConstrutorasListScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Você não pertence a nenhuma construtora'),
        findsOneWidget,
      );
    });

    testWidgets('dev sem construtoras ativas vê copy próprio e atalho ao Painel Dev', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trustedDevProvider.overrideWith((ref) => Stream.value(true)),
            userConstrutorasProvider.overrideWith((ref) async => []),
          ],
          child: const MaterialApp(home: ConstrutorasListScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Nenhuma construtora ativa encontrada'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Gerenciar Construtoras no Painel Dev'),
        findsOneWidget,
      );
    });

    testWidgets('card navega para Loteamentos se possuir módulo', (
      tester,
    ) async {
      String? lastPushed;
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const ConstrutorasListScreen(),
          ),
        ],
        redirect: (context, state) {
          if (state.uri.path != '/') {
            lastPushed = state.uri.path;
          }
          return null;
        },
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trustedDevProvider.overrideWith((ref) => Stream.value(false)),
            userConstrutorasProvider.overrideWith((ref) async => [_c('c1')]),
            construtoraPermissionProvider('c1').overrideWith(
              (ref) => Stream.value({
                'isActive': true,
                'isAdmin': false,
                'modules': ['lotes'],
              }),
            ),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Construtora c1'));
      await tester.pumpAndSettle();

      expect(lastPushed, '/construtoras/c1/loteamentos');
    });

    testWidgets(
      'card navega para Loteamentos para operario ativo mesmo sem modulo global',
      (tester) async {
        String? lastPushed;
        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => const ConstrutorasListScreen(),
            ),
          ],
          redirect: (context, state) {
            if (state.uri.path != '/') {
              lastPushed = state.uri.path;
            }
            return null;
          },
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              trustedDevProvider.overrideWith((ref) => Stream.value(false)),
              userConstrutorasProvider.overrideWith((ref) async => [_c('c1')]),
              construtoraPermissionProvider('c1').overrideWith(
                (ref) => Stream.value({
                  'isActive': true,
                  'isAdmin': false,
                  'modules': <String>[],
                }),
              ),
            ],
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Construtora c1'));
        await tester.pumpAndSettle();

        expect(lastPushed, '/construtoras/c1/loteamentos');
      },
    );

    testWidgets(
      'card com logoUrl válida exibe apenas a logo sem sobrepor nome ou gradiente e navega ao tocar',
      (tester) async {
        final previousOverrides = HttpOverrides.current;
        _FakeImageHttpOverrides.reset();
        HttpOverrides.global = _FakeImageHttpOverrides();
        addTearDown(() {
          _FakeImageHttpOverrides.reset();
          HttpOverrides.global = previousOverrides;
          PaintingBinding.instance.imageCache.clear();
        });

        String? lastPushed;
        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => const ConstrutorasListScreen(),
            ),
          ],
          redirect: (context, state) {
            if (state.uri.path != '/') {
              lastPushed = state.uri.path;
            }
            return null;
          },
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              trustedDevProvider.overrideWith((ref) => Stream.value(false)),
              userConstrutorasProvider.overrideWith(
                (ref) async => [
                  _c('Logo', logoUrl: '  https://example.com/logo.png  '),
                ],
              ),
              construtoraPermissionProvider('Logo').overrideWith(
                (ref) => Stream.value({'isActive': true, 'isAdmin': false}),
              ),
            ],
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pumpAndSettle();

        final cardFinder = find.byKey(const Key('construtora-card-Logo'));
        expect(cardFinder, findsOneWidget);
        expect(
          find.descendant(of: cardFinder, matching: find.byType(Image)),
          findsOneWidget,
        );
        expect(find.text('Construtora Logo'), findsNothing);
        expect(find.byIcon(Icons.business), findsNothing);
        expect(find.byTooltip('Construtora Logo'), findsOneWidget);
        expect(find.bySemanticsLabel('Construtora Logo'), findsOneWidget);

        final gradientContainers = tester
            .widgetList<Container>(
              find.descendant(of: cardFinder, matching: find.byType(Container)),
            )
            .where((c) {
              final dec = c.decoration;
              return dec is BoxDecoration && dec.gradient is LinearGradient;
            });
        expect(gradientContainers, isEmpty);

        await tester.tap(cardFinder);
        await tester.pumpAndSettle();

        expect(lastPushed, '/construtoras/Logo/loteamentos');
      },
    );

    testWidgets(
      'card exibe fallback durante o carregamento da logo e remove sobreposição ao concluir',
      (tester) async {
        final previousOverrides = HttpOverrides.current;
        final responseGate = Completer<void>();
        _FakeImageHttpOverrides.reset();
        _FakeImageHttpOverrides.beforeResponse = () => responseGate.future;
        HttpOverrides.global = _FakeImageHttpOverrides();
        addTearDown(() {
          if (!responseGate.isCompleted) {
            responseGate.complete();
          }
          _FakeImageHttpOverrides.reset();
          HttpOverrides.global = previousOverrides;
          PaintingBinding.instance.imageCache.clear();
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              trustedDevProvider.overrideWith((ref) => Stream.value(false)),
              userConstrutorasProvider.overrideWith(
                (ref) async => [
                  _c('Carregando', logoUrl: 'https://example.com/loading.png'),
                ],
              ),
            ],
            child: const MaterialApp(home: ConstrutorasListScreen()),
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.byIcon(Icons.business), findsOneWidget);
        expect(find.text('Construtora Carregando'), findsOneWidget);

        responseGate.complete();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pumpAndSettle();

        expect(find.byType(Image), findsOneWidget);
        expect(find.byIcon(Icons.business), findsNothing);
        expect(find.text('Construtora Carregando'), findsNothing);
      },
    );

    testWidgets(
      'card com logoUrl vazia, espaços ou esquema inválido exibe fallback com ícone e nome sem Image',
      (tester) async {
        for (final invalidUrl in ['   ', 'ftp://example.com/logo.png']) {
          await tester.pumpWidget(
            ProviderScope(
              key: ValueKey('invalid-$invalidUrl'),
              overrides: [
                trustedDevProvider.overrideWith((ref) => Stream.value(false)),
                userConstrutorasProvider.overrideWith(
                  (ref) async => [_c('Invalida', logoUrl: invalidUrl)],
                ),
              ],
              child: const MaterialApp(home: ConstrutorasListScreen()),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(Image), findsNothing);
          expect(find.byIcon(Icons.business), findsOneWidget);
          expect(find.text('Construtora Invalida'), findsOneWidget);
        }
      },
    );

    testWidgets(
      'card com falha no carregamento da logo exibe fallback com ícone e nome',
      (tester) async {
        final previousOverrides = HttpOverrides.current;
        _FakeImageHttpOverrides.reset();
        _FakeImageHttpOverrides.statusResolver = (_) => HttpStatus.notFound;
        HttpOverrides.global = _FakeImageHttpOverrides();
        addTearDown(() {
          _FakeImageHttpOverrides.reset();
          HttpOverrides.global = previousOverrides;
          PaintingBinding.instance.imageCache.clear();
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              trustedDevProvider.overrideWith((ref) => Stream.value(false)),
              userConstrutorasProvider.overrideWith(
                (ref) async => [
                  _c('Quebrada', logoUrl: 'https://example.com/404.png'),
                ],
              ),
            ],
            child: const MaterialApp(home: ConstrutorasListScreen()),
          ),
        );
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.business), findsOneWidget);
        expect(find.text('Construtora Quebrada'), findsOneWidget);
      },
    );

    testWidgets(
      'Painel Dev em smartphone exibe somente ícone da chave e navega para /dev',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        String? lastPushed;
        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => const ConstrutorasListScreen(),
            ),
          ],
          redirect: (context, state) {
            if (state.uri.path != '/') {
              lastPushed = state.uri.path;
            }
            return null;
          },
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              trustedDevProvider.overrideWith((ref) => Stream.value(true)),
              userConstrutorasProvider.overrideWith((ref) async => [_c('c1')]),
            ],
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();

        final devButtonFinder = find.byKey(const Key('dev-panel-button'));
        expect(devButtonFinder, findsOneWidget);
        expect(tester.widget(devButtonFinder), isA<IconButton>());
        expect(
          find.descendant(
            of: devButtonFinder,
            matching: find.byIcon(Icons.build),
          ),
          findsOneWidget,
        );
        expect(find.text('Painel Dev'), findsNothing);
        expect(find.byTooltip('Painel Dev'), findsOneWidget);

        await tester.tap(devButtonFinder);
        await tester.pumpAndSettle();

        expect(lastPushed, '/dev');
      },
    );

    testWidgets(
      'Painel Dev em desktop exibe ícone e texto Painel Dev e navega para /dev',
      (tester) async {
        tester.view.physicalSize = const Size(1024, 768);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        String? lastPushed;
        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => const ConstrutorasListScreen(),
            ),
          ],
          redirect: (context, state) {
            if (state.uri.path != '/') {
              lastPushed = state.uri.path;
            }
            return null;
          },
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              trustedDevProvider.overrideWith((ref) => Stream.value(true)),
              userConstrutorasProvider.overrideWith((ref) async => [_c('c1')]),
            ],
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();

        final devButtonFinder = find.byKey(const Key('dev-panel-button'));
        expect(devButtonFinder, findsOneWidget);
        expect(
          find.descendant(
            of: devButtonFinder,
            matching: find.text('Painel Dev'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: devButtonFinder,
            matching: find.byIcon(Icons.build),
          ),
          findsOneWidget,
        );

        await tester.tap(devButtonFinder);
        await tester.pumpAndSettle();

        expect(lastPushed, '/dev');
      },
    );

    testWidgets(
      'Painel Dev respeita o breakpoint 600px vs 601px e não gera overflow em 320px',
      (tester) async {
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });
        tester.view.devicePixelRatio = 1.0;

        for (final width in [320.0, 600.0]) {
          tester.view.physicalSize = Size(width, 640);
          await tester.pumpWidget(
            ProviderScope(
              key: ValueKey('compact-$width'),
              overrides: [
                trustedDevProvider.overrideWith((ref) => Stream.value(true)),
                userConstrutorasProvider.overrideWith(
                  (ref) async => [_c('c1')],
                ),
              ],
              child: const MaterialApp(home: ConstrutorasListScreen()),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          final devButtonFinder = find.byKey(const Key('dev-panel-button'));
          expect(devButtonFinder, findsOneWidget);
          expect(tester.widget(devButtonFinder), isA<IconButton>());
          expect(find.text('Painel Dev'), findsNothing);
        }

        tester.view.physicalSize = const Size(601, 640);
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey('expanded-601'),
            overrides: [
              trustedDevProvider.overrideWith((ref) => Stream.value(true)),
              userConstrutorasProvider.overrideWith((ref) async => [_c('c1')]),
            ],
            child: const MaterialApp(home: ConstrutorasListScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final devButtonFinder = find.byKey(const Key('dev-panel-button'));
        expect(devButtonFinder, findsOneWidget);
        expect(
          find.descendant(
            of: devButtonFinder,
            matching: find.text('Painel Dev'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'usuário não-dev não vê botão Painel Dev nem em mobile nem em desktop',
      (tester) async {
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        for (final size in [const Size(390, 844), const Size(1024, 768)]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;

          await tester.pumpWidget(
            ProviderScope(
              key: ValueKey('non-dev-${size.width}'),
              overrides: [
                trustedDevProvider.overrideWith((ref) => Stream.value(false)),
                userConstrutorasProvider.overrideWith(
                  (ref) async => [_c('c1')],
                ),
              ],
              child: const MaterialApp(home: ConstrutorasListScreen()),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byKey(const Key('dev-panel-button')), findsNothing);
        }
      },
    );
  });
}
