import 'package:app/src/common_widgets/sigo_empty_state.dart';
import 'package:app/src/common_widgets/sigo_error_state.dart';
import 'package:app/src/common_widgets/sigo_layout.dart';
import 'package:app/src/common_widgets/sigo_module_card.dart';
import 'package:app/src/common_widgets/sigo_sidebar.dart';
import 'package:app/src/common_widgets/sigo_top_bar.dart';
import 'package:app/src/design_system/sigo_theme.dart';
import 'package:app/src/design_system/sigo_theme_mode_provider.dart';
import 'package:app/src/features/authentication/data/auth_repository.dart';
import 'package:app/src/features/authentication/data/user_repository.dart';
import 'package:app/src/features/investidor/presentation/theme/investidor_theme.dart';
import 'package:app/src/features/notifications/data/notifications_repository.dart';
import 'package:app/src/sync/sync_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _ThemeSmokeApp extends ConsumerWidget {
  const _ThemeSmokeApp();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(sigoThemeModeProvider);

    return MaterialApp(
      title: 'SIGO Smoke',
      theme: SigoTheme.lightTheme,
      darkTheme: SigoTheme.darkTheme,
      themeMode: themeMode,
      home: SigoLayout(
        title: 'Painel Global',
        activeRoute: '/',
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  SigoModuleCard(
                    icon: Icons.apartment,
                    title: 'Obras',
                    onTap: () {},
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const SigoEmptyState(message: 'Nenhum registro pendente'),
              const SizedBox(height: 16),
              SigoErrorState(
                message: 'Falha ao carregar dados',
                onRetry: () {},
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _buildScopedSmokeApp() {
  return ProviderScope(
    overrides: [
      authStateChangesProvider.overrideWith((ref) => Stream.value(null)),
      trustedDevProvider.overrideWith((ref) => Stream.value(false)),
      unreadNotificationsCountProvider.overrideWithValue(0),
      syncQueueStreamProvider.overrideWith((ref) => Stream.value(const [])),
    ],
    child: const _ThemeSmokeApp(),
  );
}

void main() {
  group('SigoTheme invariants', () {
    test('preserva tokens obrigatorios de lightExtension, darkExtension e alias extension', () {
      expect(SigoTheme.extension, equals(SigoTheme.lightExtension));

      expect(SigoTheme.lightExtension.isDark, isFalse);
      expect(
        SigoTheme.lightExtension.surfaceBase,
        equals(const Color(0xFFF4F7FB)),
      );
      expect(
        SigoTheme.lightExtension.lotPausedBg,
        equals(const Color(0xFFFFF7ED)),
      );
      expect(
        SigoTheme.lightExtension.lotDelayedBg,
        equals(const Color(0xFFFEF2F2)),
      );
      expect(
        SigoTheme.lightExtension.lotCompleteInk,
        equals(const Color(0xFF1E40AF)),
      );
      expect(
        SigoTheme.lightExtension.lotOnTimeBg,
        equals(const Color(0xFFF0FDF4)),
      );

      expect(SigoTheme.darkExtension.isDark, isTrue);
      expect(
        SigoTheme.darkExtension.surfaceBase,
        equals(const Color(0xFF090D16)),
      );
      expect(
        SigoTheme.darkExtension.actionBlue,
        equals(const Color(0xFFD4AF37)),
      );
      expect(
        SigoTheme.darkExtension.onAccent,
        equals(const Color(0xFF090D16)),
      );

      expect(SigoTheme.lightTheme.brightness, equals(Brightness.light));
      expect(
        SigoTheme.lightTheme.scaffoldBackgroundColor,
        equals(SigoTheme.lightExtension.surfaceBase),
      );
      expect(
        SigoTheme.lightTheme.extension<SigoThemeExtension>(),
        equals(SigoTheme.lightExtension),
      );

      expect(SigoTheme.darkTheme.brightness, equals(Brightness.dark));
      expect(
        SigoTheme.darkTheme.scaffoldBackgroundColor,
        equals(SigoTheme.darkExtension.surfaceBase),
      );
      expect(
        SigoTheme.darkTheme.extension<SigoThemeExtension>(),
        equals(SigoTheme.darkExtension),
      );
    });
  });

  group('ThemeMode provider synchronization', () {
    test('sincroniza imediatamente sigoThemeModeProvider e investidorThemeModeProvider', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(sigoThemeModeProvider), equals(ThemeMode.dark));
      expect(
        container.read(investidorThemeModeProvider),
        equals(ThemeMode.dark),
      );

      container.read(sigoThemeModeProvider.notifier).toggle();
      expect(container.read(sigoThemeModeProvider), equals(ThemeMode.light));
      expect(
        container.read(investidorThemeModeProvider),
        equals(ThemeMode.light),
      );

      container.read(investidorThemeModeProvider.notifier).toggle();
      expect(container.read(sigoThemeModeProvider), equals(ThemeMode.dark));
      expect(
        container.read(investidorThemeModeProvider),
        equals(ThemeMode.dark),
      );

      container
          .read(investidorThemeModeProvider.notifier)
          .setMode(ThemeMode.light);
      expect(container.read(sigoThemeModeProvider), equals(ThemeMode.light));
      expect(
        container.read(investidorThemeModeProvider),
        equals(ThemeMode.light),
      );

      container.read(sigoThemeModeProvider.notifier).setMode(ThemeMode.dark);
      expect(container.read(sigoThemeModeProvider), equals(ThemeMode.dark));
      expect(
        container.read(investidorThemeModeProvider),
        equals(ThemeMode.dark),
      );
    });
  });

  group('Global theme smoke tests across viewports', () {
    testWidgets(
      'renderiza shell e componentes em 1280x800 (desktop) com toggle pill Aurora/Obsidian sem overflow',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(_buildScopedSmokeApp());
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(SigoLayout), findsOneWidget);
        expect(find.byType(SigoTopBar), findsOneWidget);
        expect(find.byType(SigoSidebar), findsOneWidget);
        expect(find.byType(SigoModuleCard), findsOneWidget);
        expect(find.byType(SigoEmptyState), findsOneWidget);
        expect(find.byType(SigoErrorState), findsOneWidget);

        final toggleFinder = find.byKey(const Key('sigo-theme-toggle'));
        expect(toggleFinder, findsOneWidget);
        expect(tester.widget(toggleFinder), isA<InkWell>());
        expect(find.text('Aurora'), findsOneWidget);
        expect(find.text('Obsidian'), findsNothing);

        final darkScaffold = tester.widget<Scaffold>(find.byType(Scaffold));
        expect(
          darkScaffold.backgroundColor,
          equals(SigoTheme.darkExtension.surfaceBase),
        );

        await tester.tap(toggleFinder);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Obsidian'), findsOneWidget);
        expect(find.text('Aurora'), findsNothing);

        final lightScaffold = tester.widget<Scaffold>(find.byType(Scaffold));
        expect(
          lightScaffold.backgroundColor,
          equals(SigoTheme.lightExtension.surfaceBase),
        );
      },
    );

    testWidgets(
      'renderiza shell e componentes em 360x800 (mobile) com IconButton compacto e drawer sem overflow',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(_buildScopedSmokeApp());
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(SigoLayout), findsOneWidget);
        expect(find.byType(SigoTopBar), findsOneWidget);
        expect(find.byType(SigoModuleCard), findsOneWidget);
        expect(find.byType(SigoEmptyState), findsOneWidget);
        expect(find.byType(SigoErrorState), findsOneWidget);

        final toggleFinder = find.byKey(const Key('sigo-theme-toggle'));
        expect(toggleFinder, findsOneWidget);
        expect(tester.widget(toggleFinder), isA<IconButton>());
        expect(find.text('Aurora'), findsNothing);
        expect(find.text('Obsidian'), findsNothing);
        expect(find.byIcon(Icons.light_mode_outlined), findsOneWidget);

        final darkScaffold = tester.widget<Scaffold>(find.byType(Scaffold));
        expect(
          darkScaffold.backgroundColor,
          equals(SigoTheme.darkExtension.surfaceBase),
        );

        await tester.tap(toggleFinder);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byIcon(Icons.dark_mode_outlined), findsOneWidget);

        final lightScaffold = tester.widget<Scaffold>(find.byType(Scaffold));
        expect(
          lightScaffold.backgroundColor,
          equals(SigoTheme.lightExtension.surfaceBase),
        );

        await tester.tap(find.byKey(const Key('sigo-hamburger-button')));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(SigoSidebar), findsOneWidget);
      },
    );
  });
}
