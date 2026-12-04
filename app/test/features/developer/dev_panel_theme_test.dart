import 'dart:math' as math;

import 'package:app/src/design_system/sigo_theme.dart';
import 'package:app/src/features/authentication/data/auth_repository.dart';
import 'package:app/src/features/authentication/data/user_repository.dart';
import 'package:app/src/features/authentication/domain/app_user.dart';
import 'package:app/src/features/construtoras/data/membros_repository.dart';
import 'package:app/src/features/developer/data/dev_users_repository.dart';
import 'package:app/src/features/developer/presentation/dev_construtoras_list_screen.dart';
import 'package:app/src/features/developer/presentation/user_admin_dialogs.dart';
import 'package:app/src/features/developer/presentation/user_details_screen.dart';
import 'package:app/src/features/developer/presentation/users_list_screen.dart';
import 'package:app/src/features/notifications/data/notifications_repository.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeUser extends Fake implements User {
  @override
  final String uid;
  @override
  final String? email;

  _FakeUser({required this.uid, this.email});
}

class _FakeMembrosRepository extends MembrosRepository {
  _FakeMembrosRepository() : super(null, null);
}

double _contrastRatio(Color foreground, Color background) {
  final effectiveBg = Color.alphaBlend(background, const Color(0xFF000000));
  final l1 = foreground.computeLuminance();
  final l2 = effectiveBg.computeLuminance();
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  for (final entry in {
    'Aurora Light': SigoTheme.lightTheme,
    'Obsidian Dark': SigoTheme.darkTheme,
  }.entries) {
    final modeName = entry.key;
    final theme = entry.value;
    final ext = theme.extension<SigoThemeExtension>()!;

    group('Developer Panel & Dialogs ($modeName)', () {
      testWidgets(
        'UsersListScreen aplica tokens, contraste AA em badges e botões actionBlue/onAccent',
        (tester) async {
          tester.view.physicalSize = const Size(1440, 900);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);

          final repo = DevUsersRepository(
            null,
            checkConnectivity: () async => [ConnectivityResult.wifi],
            callFunction: (name, data) async {},
          );

          final users = [
            AppUser(
              id: 'dev-1',
              email: 'dev@sigo.test',
              displayName: 'Dev Atual',
              globalRole: 'dev',
              isActive: true,
            ),
            AppUser(
              id: 'u-inactive',
              email: 'inativo@sigo.test',
              displayName: 'Usuário Inativo',
              isActive: false,
            ),
          ];

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                authStateChangesProvider.overrideWith(
                  (ref) => Stream.value(
                    _FakeUser(uid: 'dev-1', email: 'dev@sigo.test'),
                  ),
                ),
                trustedDevProvider.overrideWith((ref) => Stream.value(true)),
                unreadNotificationsCountProvider.overrideWith((ref) => 0),
                allUsersStreamProvider.overrideWith((ref) => Stream.value(users)),
                allConstrutorasMapProvider
                    .overrideWith((ref) => Stream.value({'c1': 'Construtora C1'})),
                allUserMembershipsProvider.overrideWith(
                  (ref) => Stream.value({
                    'u-inactive': [
                      {'_cId': 'c1', 'role': 'owner', 'isOwner': true},
                    ],
                  }),
                ),
                allPendingRequestsProvider.overrideWith(
                  (ref) => Stream.value([
                    {
                      'id': 'req-1',
                      'email': 'novo@sigo.test',
                      'displayName': 'Novo Solicitado',
                      'construtoraId': 'c1',
                      'role': 'member',
                    },
                  ]),
                ),
                devUsersRepositoryProvider.overrideWithValue(repo),
                membrosRepositoryProvider.overrideWithValue(
                  _FakeMembrosRepository(),
                ),
              ],
              child: MaterialApp(
                theme: theme,
                home: const UsersListScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final novoBtnFinder = find.ancestor(
            of: find.text('Novo Usuário'),
            matching: find.byWidgetPredicate((w) => w is ElevatedButton),
          );
          final novoBtn = tester.widget<ElevatedButton>(novoBtnFinder);
          expect(novoBtn.style?.backgroundColor?.resolve({}), ext.actionBlue);
          expect(novoBtn.style?.foregroundColor?.resolve({}), ext.onAccent);

          for (final badgeLabel in ['INATIVO', 'DEV', 'PROPRIETÁRIO']) {
            final textWidget = tester.widget<Text>(find.text(badgeLabel).first);
            final container = tester.widget<Container>(
              find
                  .ancestor(
                    of: find.text(badgeLabel).first,
                    matching: find.byType(Container),
                  )
                  .first,
            );
            final box = container.decoration! as BoxDecoration;
            final compositedBg = Color.alphaBlend(
              box.color!,
              ext.surfaceRaised,
            );
            expect(
              _contrastRatio(textWidget.style!.color!, compositedBg),
              greaterThanOrEqualTo(4.5),
              reason: 'Contraste insuficiente para $badgeLabel em $modeName',
            );
          }
        },
      );

      testWidgets(
        'UserDetailsScreen e user_admin_dialogs usam danger/onAccent e tokens semânticos',
        (tester) async {
          tester.view.physicalSize = const Size(1440, 900);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);

          final fakeDb = FakeFirebaseFirestore();
          await fakeDb.collection('users').doc('u-target').set({
            'id': 'u-target',
            'email': 'target@sigo.test',
            'displayName': 'Alvo Teste',
            'globalRole': 'user',
            'isActive': true,
          });

          final repo = DevUsersRepository(
            null,
            checkConnectivity: () async => [ConnectivityResult.wifi],
            callFunction: (name, data) async {},
          );

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                authStateChangesProvider.overrideWith(
                  (ref) => Stream.value(
                    _FakeUser(uid: 'dev-1', email: 'dev@sigo.test'),
                  ),
                ),
                trustedDevProvider.overrideWith((ref) => Stream.value(true)),
                unreadNotificationsCountProvider.overrideWith((ref) => 0),
                devUsersRepositoryProvider.overrideWithValue(repo),
              ],
              child: MaterialApp(
                theme: theme,
                home: UserDetailsScreen(userId: 'u-target', firestore: fakeDb),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final deleteBtn = tester.widget<ElevatedButton>(
            find.byKey(const Key('user-details-delete-btn')),
          );
          expect(deleteBtn.style?.backgroundColor?.resolve({}), ext.danger);
          expect(deleteBtn.style?.foregroundColor?.resolve({}), ext.onAccent);

          await tester.tap(find.byKey(const Key('user-details-delete-btn')));
          await tester.pumpAndSettle();

          final confirmDeleteBtn = tester.widget<ElevatedButton>(
            find.widgetWithText(ElevatedButton, 'Excluir'),
          );
          expect(
            confirmDeleteBtn.style?.backgroundColor?.resolve({}),
            ext.danger,
          );
          expect(
            confirmDeleteBtn.style?.foregroundColor?.resolve({}),
            ext.onAccent,
          );
        },
      );

      testWidgets(
        'user_admin_dialogs ResetPasswordDialog usa actionBlue/onAccent',
        (tester) async {
          await tester.pumpWidget(
            MaterialApp(
              theme: theme,
              home: Scaffold(
                body: Builder(
                  builder: (context) => ElevatedButton(
                    onPressed: () => showResetPasswordDialog(
                      context,
                      userLabel: 'Alvo (alvo@sigo.test)',
                    ),
                    child: const Text('abrir'),
                  ),
                ),
              ),
            ),
          );

          await tester.tap(find.text('abrir'));
          await tester.pumpAndSettle();

          final confirmBtn = tester.widget<ElevatedButton>(
            find.widgetWithText(ElevatedButton, 'Confirmar Redefinição'),
          );
          expect(confirmBtn.style?.backgroundColor?.resolve({}), ext.actionBlue);
          expect(confirmBtn.style?.foregroundColor?.resolve({}), ext.onAccent);

          expect(
            find.byType(DevConstrutorasListScreen),
            findsNothing,
          );
        },
      );
    });
  }
}
