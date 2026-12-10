import 'package:app/src/common_widgets/access_guard.dart';
import 'package:app/src/features/authentication/data/user_repository.dart';
import 'package:app/src/features/loteamentos/data/loteamento_repository.dart';
import 'package:app/src/features/loteamentos/domain/loteamento.dart';
import 'package:app/src/features/obras/domain/obra_member.dart';
import 'package:app/src/features/obras/presentation/current_permissions_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('trusted dev reaches obra without memberships', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          trustedDevProvider.overrideWith((ref) => Stream.value(true)),
        ],
        child: const MaterialApp(
          home: AccessGuard(
            construtoraId: 'A',
            obraId: 'B',
            module: 'diario',
            child: Text('global access'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('global access'), findsOneWidget);
  });

  testWidgets(
    'inactive membership denies central module despite legacy flags',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trustedDevProvider.overrideWith((ref) => Stream.value(false)),
            construtoraPermissionProvider('A').overrideWith(
              (ref) => Stream.value({
                'isActive': false,
                'isAdmin': true,
                'modules': ['estoque'],
              }),
            ),
          ],
          child: const MaterialApp(
            home: AccessGuard(
              construtoraId: 'A',
              module: 'estoque',
              child: Text('secret'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('secret'), findsNothing);
      expect(find.text('Acesso Negado'), findsOneWidget);
    },
  );

  testWidgets('rota direta nao autorizada em obra bloqueia via AccessGuard', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          trustedDevProvider.overrideWith((ref) => Stream.value(false)),
          construtoraPermissionProvider('c1').overrideWith(
            (ref) => Stream.value({'isActive': true, 'isAdmin': false}),
          ),
          currentPermissionsProvider((construtoraId: 'c1', obraId: 'obraB'))
              .overrideWith(
                (ref) => Stream.value(
                  ObraMember(
                    userId: 'u1',
                    isActive: true,
                    isAdmin: false,
                    modules: ['lotes'],
                    joinedAt: DateTime(2025),
                  ),
                ),
              ),
        ],
        child: const MaterialApp(
          home: AccessGuard(
            construtoraId: 'c1',
            obraId: 'obraB',
            module: 'diario',
            child: Text('area restrita'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('area restrita'), findsNothing);
    expect(find.text('Acesso Negado'), findsOneWidget);
  });

  testWidgets('obra inativa nega acesso para usuario comum', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          trustedDevProvider.overrideWith((ref) => Stream.value(false)),
          construtoraPermissionProvider('c1').overrideWith(
            (ref) => Stream.value({'isActive': true, 'isAdmin': true}),
          ),
          obraDocProvider((construtoraId: 'c1', obraId: 'obraX'))
              .overrideWith((ref) => Stream.value({'isActive': false})),
        ],
        child: const MaterialApp(
          home: AccessGuard(
            construtoraId: 'c1',
            obraId: 'obraX',
            child: Text('painel secreto'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('painel secreto'), findsNothing);
    expect(find.text('Acesso Negado'), findsOneWidget);
  });

  testWidgets('admin de construtora nao bypassa verificaao de obra inativa', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          trustedDevProvider.overrideWith((ref) => Stream.value(false)),
          construtoraPermissionProvider('c1').overrideWith(
            (ref) => Stream.value({'isActive': true, 'isAdmin': true}),
          ),
          obraDocProvider((construtoraId: 'c1', obraId: 'obraX'))
              .overrideWith((ref) => Stream.value({'isActive': false})),
        ],
        child: const MaterialApp(
          home: AccessGuard(
            construtoraId: 'c1',
            obraId: 'obraX',
            child: Text('admin area'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('admin area'), findsNothing);
    expect(find.text('Acesso Negado'), findsOneWidget);
  });

  testWidgets('obra inativa preserva acesso de suporte para dev global', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          trustedDevProvider.overrideWith((ref) => Stream.value(true)),
          construtoraPermissionProvider('c1').overrideWith(
            (ref) => Stream.value({'isActive': true, 'isAdmin': true}),
          ),
          obraDocProvider((construtoraId: 'c1', obraId: 'obraX'))
              .overrideWith((ref) => Stream.value({'isActive': false})),
        ],
        child: const MaterialApp(
          home: AccessGuard(
            construtoraId: 'c1',
            obraId: 'obraX',
            child: Text('painel secreto'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('painel secreto'), findsOneWidget);
  });

  testWidgets(
    'allowedModules como unico campo concede acesso via currentPermissionsProvider',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trustedDevProvider.overrideWith((ref) => Stream.value(false)),
            construtoraPermissionProvider('c1').overrideWith(
              (ref) => Stream.value({'isActive': true, 'isAdmin': false}),
            ),
            currentPermissionsProvider((construtoraId: 'c1', obraId: 'obraY'))
                .overrideWith(
                  (ref) => Stream.value(
                    ObraMember(
                      userId: 'u1',
                      isActive: true,
                      isAdmin: false,
                      modules: ['diario'],
                      joinedAt: DateTime(2025),
                    ),
                  ),
                ),
          ],
          child: const MaterialApp(
            home: AccessGuard(
              construtoraId: 'c1',
              obraId: 'obraY',
              module: 'diario',
              child: Text('modulo diario'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('modulo diario'), findsOneWidget);
    },
  );

  testWidgets(
    'AccessGuard construtora-level module check with allowedModules fallback',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trustedDevProvider.overrideWith((ref) => Stream.value(false)),
            construtoraPermissionProvider('c1').overrideWith(
              (ref) => Stream.value({
                'isActive': true,
                'isAdmin': false,
                'allowedModules': ['diario'],
              }),
            ),
          ],
          child: const MaterialApp(
            home: AccessGuard(
              construtoraId: 'c1',
              obraId: null,
              module: 'diario',
              child: Text('allowed via fallback'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('allowed via fallback'), findsOneWidget);
    },
  );

  testWidgets('admin de construtora com obra ativa recebe acesso', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          trustedDevProvider.overrideWith((ref) => Stream.value(false)),
          construtoraPermissionProvider('c1').overrideWith(
            (ref) => Stream.value({'isActive': true, 'isAdmin': true}),
          ),
          currentPermissionsProvider((construtoraId: 'c1', obraId: 'obraA'))
              .overrideWith(
                (ref) => Stream.value(
                  ObraMember(
                    userId: 'u1',
                    isActive: true,
                    isAdmin: true,
                    modules: ['diario', 'lotes', 'estoque'],
                    joinedAt: DateTime(2025),
                  ),
                ),
              ),
        ],
        child: const MaterialApp(
          home: AccessGuard(
            construtoraId: 'c1',
            obraId: 'obraA',
            child: Text('painel admin'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('painel admin'), findsOneWidget);
  });

  testWidgets('admin de construtora sem doc de obra recebe acesso (fallback)', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          trustedDevProvider.overrideWith((ref) => Stream.value(false)),
          construtoraPermissionProvider('c1').overrideWith(
            (ref) => Stream.value({'isActive': true, 'isOwner': true}),
          ),
          currentPermissionsProvider((construtoraId: 'c1', obraId: 'obraB'))
              .overrideWith(
                (ref) => Stream.value(
                  ObraMember(
                    userId: 'u1',
                    isActive: true,
                    isAdmin: true,
                    modules: ['diario', 'lotes', 'estoque'],
                    joinedAt: DateTime(2025),
                  ),
                ),
              ),
        ],
        child: const MaterialApp(
          home: AccessGuard(
            construtoraId: 'c1',
            obraId: 'obraB',
            child: Text('painel owner'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('painel owner'), findsOneWidget);
  });

  testWidgets('membro central com modules libera modulo sem allowedModules', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          trustedDevProvider.overrideWith((ref) => Stream.value(false)),
          construtoraPermissionProvider('c1').overrideWith(
            (ref) => Stream.value({
              'isActive': true,
              'isAdmin': false,
              'modules': ['diario'],
            }),
          ),
        ],
        child: const MaterialApp(
          home: AccessGuard(
            construtoraId: 'c1',
            module: 'diario',
            child: Text('central diario'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('central diario'), findsOneWidget);
  });

  testWidgets(
    'adminOnly+module lotes nega membro ativo nao-admin mesmo com o modulo',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trustedDevProvider.overrideWith((ref) => Stream.value(false)),
            construtoraPermissionProvider('c1').overrideWith(
              (ref) => Stream.value({
                'isActive': true,
                'isAdmin': false,
                'modules': ['lotes'],
              }),
            ),
          ],
          child: const MaterialApp(
            home: AccessGuard(
              construtoraId: 'c1',
              module: 'lotes',
              adminOnly: true,
              child: Text('novo lote'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('novo lote'), findsNothing);
      expect(find.text('Acesso Negado'), findsOneWidget);
    },
  );

  testWidgets('module lotes sem o modulo central nega membro ativo nao-admin', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          trustedDevProvider.overrideWith((ref) => Stream.value(false)),
          construtoraPermissionProvider('c1').overrideWith(
            (ref) => Stream.value({
              'isActive': true,
              'isAdmin': false,
              'modules': ['diario'],
            }),
          ),
        ],
        child: const MaterialApp(
          home: AccessGuard(
            construtoraId: 'c1',
            module: 'lotes',
            child: Text('lotes'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('lotes'), findsNothing);
    expect(find.text('Acesso Negado'), findsOneWidget);
  });

  testWidgets(
    'module lotes com o modulo central permite membro ativo nao-admin',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trustedDevProvider.overrideWith((ref) => Stream.value(false)),
            construtoraPermissionProvider('c1').overrideWith(
              (ref) => Stream.value({
                'isActive': true,
                'isAdmin': false,
                'modules': ['lotes'],
              }),
            ),
          ],
          child: const MaterialApp(
            home: AccessGuard(
              construtoraId: 'c1',
              module: 'lotes',
              child: Text('lotes'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('lotes'), findsOneWidget);
    },
  );

  testWidgets('adminOnly+module lotes permite admin de construtora', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          trustedDevProvider.overrideWith((ref) => Stream.value(false)),
          construtoraPermissionProvider('c1').overrideWith(
            (ref) => Stream.value({'isActive': true, 'isAdmin': true}),
          ),
        ],
        child: const MaterialApp(
          home: AccessGuard(
            construtoraId: 'c1',
            module: 'lotes',
            adminOnly: true,
            child: Text('novo lote'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('novo lote'), findsOneWidget);
  });

  group('Acesso por escopo de loteamento', () {
    testWidgets(
      'ADMIN_LOTEAMENTO: operario da construtora + admin na obra L1 acessa L1 com adminOnly',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              trustedDevProvider.overrideWith((ref) => Stream.value(false)),
              construtoraPermissionProvider('c1').overrideWith(
                (ref) => Stream.value({
                  'isActive': true,
                  'isAdmin': false,
                  'modules': <String>[],
                }),
              ),
              watchLoteamentosProvider((construtoraId: 'c1')).overrideWith(
                (ref) => Stream.value([
                  Loteamento(
                    id: 'L1',
                    construtoraId: 'c1',
                    name: 'Loteamento L1',
                    createdAt: DateTime(2026),
                    updatedAt: DateTime(2026),
                  ),
                ]),
              ),
              currentPermissionsProvider((construtoraId: 'c1', obraId: 'L1'))
                  .overrideWith(
                    (ref) => Stream.value(
                      ObraMember(
                        userId: 'u1',
                        isActive: true,
                        isAdmin: true,
                        modules: const [],
                        joinedAt: DateTime(2026),
                      ),
                    ),
                  ),
            ],
            child: const MaterialApp(
              home: AccessGuard(
                construtoraId: 'c1',
                loteamentoId: 'L1',
                module: 'lotes',
                adminOnly: true,
                child: Text('gestao L1'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('gestao L1'), findsOneWidget);
      },
    );

    testWidgets(
      'CROSS_LOTEAMENTO: admin de L1 recebe Acesso Negado ao tentar L2',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              trustedDevProvider.overrideWith((ref) => Stream.value(false)),
              construtoraPermissionProvider('c1').overrideWith(
                (ref) => Stream.value({
                  'isActive': true,
                  'isAdmin': false,
                  'modules': <String>[],
                }),
              ),
              watchLoteamentosProvider((construtoraId: 'c1')).overrideWith(
                (ref) => Stream.value([
                  Loteamento(
                    id: 'L1',
                    construtoraId: 'c1',
                    name: 'Loteamento L1',
                    createdAt: DateTime(2026),
                    updatedAt: DateTime(2026),
                  ),
                ]),
              ),
              currentPermissionsProvider((construtoraId: 'c1', obraId: 'L1'))
                  .overrideWith(
                    (ref) => Stream.value(
                      ObraMember(
                        userId: 'u1',
                        isActive: true,
                        isAdmin: true,
                        modules: const ['lotes'],
                        joinedAt: DateTime(2026),
                      ),
                    ),
                  ),
              currentPermissionsProvider((construtoraId: 'c1', obraId: 'L2'))
                  .overrideWith((ref) => Stream.value(null)),
            ],
            child: const MaterialApp(
              home: AccessGuard(
                construtoraId: 'c1',
                loteamentoId: 'L2',
                module: 'lotes',
                child: Text('area L2'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('area L2'), findsNothing);
        expect(find.text('Acesso Negado'), findsOneWidget);
      },
    );

    testWidgets(
      'LEGADO_OBRA_ID: loteamento L1 com obraId O1 resolve permissao em O1',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              trustedDevProvider.overrideWith((ref) => Stream.value(false)),
              construtoraPermissionProvider('c1').overrideWith(
                (ref) => Stream.value({
                  'isActive': true,
                  'isAdmin': false,
                  'modules': <String>[],
                }),
              ),
              watchLoteamentosProvider((construtoraId: 'c1')).overrideWith(
                (ref) => Stream.value([
                  Loteamento(
                    id: 'L1',
                    construtoraId: 'c1',
                    obraId: 'O1',
                    name: 'CAOL VIDA NOVA',
                    createdAt: DateTime(2026),
                    updatedAt: DateTime(2026),
                  ),
                ]),
              ),
              currentPermissionsProvider((construtoraId: 'c1', obraId: 'O1'))
                  .overrideWith(
                    (ref) => Stream.value(
                      ObraMember(
                        userId: 'u1',
                        isActive: true,
                        isAdmin: true,
                        modules: const [],
                        joinedAt: DateTime(2026),
                      ),
                    ),
                  ),
              currentPermissionsProvider((construtoraId: 'c1', obraId: 'L1'))
                  .overrideWith((ref) => Stream.value(null)),
            ],
            child: const MaterialApp(
              home: AccessGuard(
                construtoraId: 'c1',
                loteamentoId: 'L1',
                module: 'lotes',
                adminOnly: true,
                child: Text('legado L1 via O1'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('legado L1 via O1'), findsOneWidget);
      },
    );

    testWidgets(
      'OPERARIO_SEM_VINCULO: acessa raiz /loteamentos (sem module/loteamentoId) quando ativo na construtora',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              trustedDevProvider.overrideWith((ref) => Stream.value(false)),
              construtoraPermissionProvider('c1').overrideWith(
                (ref) => Stream.value({
                  'isActive': true,
                  'isAdmin': false,
                  'modules': <String>[],
                }),
              ),
            ],
            child: const MaterialApp(
              home: AccessGuard(
                construtoraId: 'c1',
                child: Text('lista loteamentos'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('lista loteamentos'), findsOneWidget);
      },
    );

    testWidgets(
      'obraDocProvider isActive: false nega acesso em loteamentoId != null',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              trustedDevProvider.overrideWith((ref) => Stream.value(false)),
              construtoraPermissionProvider('c1').overrideWith(
                (ref) => Stream.value({'isActive': true, 'isAdmin': true}),
              ),
              watchLoteamentosProvider((construtoraId: 'c1')).overrideWith(
                (ref) => Stream.value([
                  Loteamento(
                    id: 'L1',
                    construtoraId: 'c1',
                    name: 'Loteamento L1',
                    createdAt: DateTime(2026),
                    updatedAt: DateTime(2026),
                  ),
                ]),
              ),
              currentPermissionsProvider((construtoraId: 'c1', obraId: 'L1'))
                  .overrideWith(
                    (ref) => Stream.value(
                      ObraMember(
                        userId: 'u1',
                        isActive: true,
                        isAdmin: true,
                        modules: const ['lotes'],
                        joinedAt: DateTime(2026),
                      ),
                    ),
                  ),
              obraDocProvider((construtoraId: 'c1', obraId: 'L1'))
                  .overrideWith((ref) => Stream.value({'isActive': false})),
            ],
            child: const MaterialApp(
              home: AccessGuard(
                construtoraId: 'c1',
                loteamentoId: 'L1',
                module: 'lotes',
                child: Text('area L1'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('area L1'), findsNothing);
        expect(find.text('Acesso Negado'), findsOneWidget);
      },
    );

    testWidgets(
      'nao-admin na obra: permitido sem adminOnly e bloqueado com adminOnly',
      (tester) async {
        buildOverrides() => [
          trustedDevProvider.overrideWith((ref) => Stream.value(false)),
          construtoraPermissionProvider('c1').overrideWith(
            (ref) => Stream.value({
              'isActive': true,
              'isAdmin': false,
              'modules': <String>[],
            }),
          ),
          watchLoteamentosProvider((construtoraId: 'c1')).overrideWith(
            (ref) => Stream.value([
              Loteamento(
                id: 'L1',
                construtoraId: 'c1',
                name: 'Loteamento L1',
                createdAt: DateTime(2026),
                updatedAt: DateTime(2026),
              ),
            ]),
          ),
          currentPermissionsProvider((construtoraId: 'c1', obraId: 'L1'))
              .overrideWith(
                (ref) => Stream.value(
                  ObraMember(
                    userId: 'u1',
                    isActive: true,
                    isAdmin: false,
                    modules: const ['lotes'],
                    joinedAt: DateTime(2026),
                  ),
                ),
              ),
        ];

        await tester.pumpWidget(
          ProviderScope(
            overrides: buildOverrides(),
            child: const MaterialApp(
              home: AccessGuard(
                construtoraId: 'c1',
                loteamentoId: 'L1',
                module: 'lotes',
                child: Text('leitura L1'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('leitura L1'), findsOneWidget);

        await tester.pumpWidget(
          ProviderScope(
            overrides: buildOverrides(),
            child: const MaterialApp(
              home: AccessGuard(
                construtoraId: 'c1',
                loteamentoId: 'L1',
                module: 'lotes',
                adminOnly: true,
                child: Text('criacao L1'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('criacao L1'), findsNothing);
        expect(find.text('Acesso Negado'), findsOneWidget);
      },
    );

    testWidgets(
      'centralModules lotes + obra de outro modulo permite sem adminOnly e nega com adminOnly',
      (tester) async {
        buildOverrides() => [
          trustedDevProvider.overrideWith((ref) => Stream.value(false)),
          construtoraPermissionProvider('c1').overrideWith(
            (ref) => Stream.value({
              'isActive': true,
              'isAdmin': false,
              'modules': ['lotes'],
            }),
          ),
          watchLoteamentosProvider((construtoraId: 'c1')).overrideWith(
            (ref) => Stream.value([
              Loteamento(
                id: 'L1',
                construtoraId: 'c1',
                name: 'Loteamento L1',
                createdAt: DateTime(2026),
                updatedAt: DateTime(2026),
              ),
            ]),
          ),
          currentPermissionsProvider((construtoraId: 'c1', obraId: 'L1'))
              .overrideWith(
                (ref) => Stream.value(
                  ObraMember(
                    userId: 'u1',
                    isActive: true,
                    isAdmin: false,
                    modules: const ['diario'],
                    joinedAt: DateTime(2026),
                  ),
                ),
              ),
        ];

        await tester.pumpWidget(
          ProviderScope(
            overrides: buildOverrides(),
            child: const MaterialApp(
              home: AccessGuard(
                construtoraId: 'c1',
                loteamentoId: 'L1',
                module: 'lotes',
                child: Text('modulo central ok'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('modulo central ok'), findsOneWidget);

        await tester.pumpWidget(
          ProviderScope(
            overrides: buildOverrides(),
            child: const MaterialApp(
              home: AccessGuard(
                construtoraId: 'c1',
                loteamentoId: 'L1',
                module: 'lotes',
                adminOnly: true,
                child: Text('adminOnly negado'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('adminOnly negado'), findsNothing);
        expect(find.text('Acesso Negado'), findsOneWidget);
      },
    );

    testWidgets(
      'loteamento de outra construtora e negado inclusive para admin da construtora',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              trustedDevProvider.overrideWith((ref) => Stream.value(false)),
              construtoraPermissionProvider('c1').overrideWith(
                (ref) => Stream.value({'isActive': true, 'isAdmin': true}),
              ),
              watchLoteamentosProvider((construtoraId: 'c1')).overrideWith(
                (ref) => Stream.value([
                  Loteamento(
                    id: 'L1',
                    construtoraId: 'c1',
                    name: 'Loteamento L1',
                    createdAt: DateTime(2026),
                    updatedAt: DateTime(2026),
                  ),
                ]),
              ),
            ],
            child: const MaterialApp(
              home: AccessGuard(
                construtoraId: 'c1',
                loteamentoId: 'L_OUTRA',
                module: 'lotes',
                child: Text('vazamento cross-tenant'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('vazamento cross-tenant'), findsNothing);
        expect(find.text('Acesso Negado'), findsOneWidget);
      },
    );

    testWidgets(
      'erro em currentPermissionsProvider exibe mensagem de erro em vez de Acesso Negado',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              trustedDevProvider.overrideWith((ref) => Stream.value(false)),
              construtoraPermissionProvider('c1').overrideWith(
                (ref) => Stream.value({
                  'isActive': true,
                  'isAdmin': false,
                  'modules': <String>[],
                }),
              ),
              watchLoteamentosProvider((construtoraId: 'c1')).overrideWith(
                (ref) => Stream.value([
                  Loteamento(
                    id: 'L1',
                    construtoraId: 'c1',
                    name: 'Loteamento L1',
                    createdAt: DateTime(2026),
                    updatedAt: DateTime(2026),
                  ),
                ]),
              ),
              currentPermissionsProvider((construtoraId: 'c1', obraId: 'L1'))
                  .overrideWith((ref) => Stream.error(Exception('falha om'))),
            ],
            child: const MaterialApp(
              home: AccessGuard(
                construtoraId: 'c1',
                loteamentoId: 'L1',
                module: 'lotes',
                child: Text('area L1'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Acesso Negado'), findsNothing);
        expect(find.textContaining('Erro de validação:'), findsOneWidget);
      },
    );
  });

  group('Modelo híbrido e novos módulos delegáveis', () {
    testWidgets(
      'módulo na organização herda automaticamente em obra vinculada ativa',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              trustedDevProvider.overrideWith((ref) => Stream.value(false)),
              construtoraPermissionProvider('c1').overrideWith(
                (ref) => Stream.value({
                  'isActive': true,
                  'isAdmin': false,
                  'modules': ['diario'],
                }),
              ),
              currentPermissionsProvider((construtoraId: 'c1', obraId: 'o1'))
                  .overrideWith(
                    (ref) => Stream.value(
                      ObraMember(
                        userId: 'u1',
                        isActive: true,
                        isAdmin: false,
                        modules: const ['lotes'],
                        joinedAt: DateTime(2026),
                      ),
                    ),
                  ),
            ],
            child: const MaterialApp(
              home: AccessGuard(
                construtoraId: 'c1',
                obraId: 'o1',
                module: 'diario',
                child: Text('diario herdado'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('diario herdado'), findsOneWidget);
      },
    );

    testWidgets(
      'módulo financeiro, investidores e fornecedores podem ser concedidos a não-admin',
      (tester) async {
        for (final mod in ['financeiro', 'investidores', 'fornecedores']) {
          await tester.pumpWidget(
            ProviderScope(
              key: ValueKey(mod),
              overrides: [
                trustedDevProvider.overrideWith((ref) => Stream.value(false)),
                construtoraPermissionProvider('c1').overrideWith(
                  (ref) => Stream.value({
                    'isActive': true,
                    'isAdmin': false,
                    'modules': [mod],
                  }),
                ),
              ],
              child: MaterialApp(
                home: AccessGuard(
                  construtoraId: 'c1',
                  module: mod,
                  child: Text('acesso $mod'),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('acesso $mod'), findsOneWidget);
        }
      },
    );

    testWidgets(
      'módulo na organização não libera obra sem vínculo ativo na obra',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              trustedDevProvider.overrideWith((ref) => Stream.value(false)),
              construtoraPermissionProvider('c1').overrideWith(
                (ref) => Stream.value({
                  'isActive': true,
                  'isAdmin': false,
                  'modules': ['diario'],
                }),
              ),
              currentPermissionsProvider((construtoraId: 'c1', obraId: 'o1'))
                  .overrideWith((ref) => Stream.value(null)),
            ],
            child: const MaterialApp(
              home: AccessGuard(
                construtoraId: 'c1',
                obraId: 'o1',
                module: 'diario',
                child: Text('vazamento sem vinculo'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('vazamento sem vinculo'), findsNothing);
        expect(find.text('Acesso Negado'), findsOneWidget);
      },
    );
  });
}
