import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:go_router/go_router.dart';

import '../features/authentication/data/auth_repository.dart';
import '../features/authentication/data/user_repository.dart';
import '../features/authentication/domain/app_user.dart';

import '../features/authentication/routing/auth_routes.dart';
import '../features/developer/routing/dev_routes.dart';
import '../features/construtoras/routing/construtora_routes.dart';
import '../features/investidor/application/investidor_providers.dart';
import '../features/investidor/domain/investidor_models.dart';
import '../features/investidor/routing/investidor_routes.dart';

class ErrorScreen extends StatelessWidget {
  final Exception? error;
  const ErrorScreen({super.key, this.error});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Página não encontrada')),
      body: Center(
        child: Text(error?.toString() ?? 'A rota solicitada não existe.'),
      ),
    );
  }
}

class _RouterRefreshNotifier extends ChangeNotifier {
  bool _disposed = false;

  void notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class _SafeProviderState<T> {
  AsyncValue<T> value;
  bool noAppError = false;

  _SafeProviderState(this.value);
}

_SafeProviderState<T> _listenSafely<T>(
  Ref ref,
  ProviderListenable<AsyncValue<T>> provider,
  _RouterRefreshNotifier refreshNotifier,
  T fallback,
) {
  final state = _SafeProviderState<T>(AsyncValue<T>.data(fallback));
  var isInitial = true;
  try {
    ref.listen<AsyncValue<T>>(
      provider,
      (_, next) {
        if (next.hasError && next.error.toString().contains('core/no-app')) {
          state.noAppError = true;
          state.value = AsyncValue<T>.data(fallback);
        } else {
          state.noAppError = false;
          state.value = next;
        }
        if (!isInitial) {
          refreshNotifier.notify();
        }
      },
      fireImmediately: true,
    );
  } catch (error) {
    if (error.toString().contains('core/no-app')) {
      state.noAppError = true;
      state.value = AsyncValue<T>.data(fallback);
    } else {
      rethrow;
    }
  }
  isInitial = false;
  return state;
}

AsyncValue<T> _readAsyncSafely<T>(
  Ref ref,
  ProviderListenable<AsyncValue<T>> provider,
  T fallback, {
  _SafeProviderState<T>? cached,
}) {
  if (cached != null && cached.noAppError) {
    return AsyncValue<T>.data(fallback);
  }
  try {
    final state = ref.read(provider);
    if (state.hasError && state.error.toString().contains('core/no-app')) {
      if (cached != null) cached.noAppError = true;
      return AsyncValue<T>.data(fallback);
    }
    return state;
  } catch (error) {
    if (error.toString().contains('core/no-app')) {
      if (cached != null) cached.noAppError = true;
      return AsyncValue<T>.data(fallback);
    }
    rethrow;
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();

  final authCached = _listenSafely<User?>(
    ref,
    authStateChangesProvider,
    refreshNotifier,
    null,
  );
  final devCached = _listenSafely<bool>(
    ref,
    trustedDevProvider,
    refreshNotifier,
    false,
  );
  final investidorCached = _listenSafely<InvestidorProfile?>(
    ref,
    currentInvestidorProfileProvider,
    refreshNotifier,
    null,
  );
  final appUserCached = _listenSafely<AppUser?>(
    ref,
    currentAppUserProvider,
    refreshNotifier,
    null,
  );

  final router = GoRouter(
    initialLocation: '/',
    refreshListenable: refreshNotifier,
    errorBuilder: (context, state) => ErrorScreen(error: state.error),
    redirect: (context, state) {
      final authState = _readAsyncSafely<User?>(
        ref,
        authStateChangesProvider,
        null,
        cached: authCached,
      );
      if (authState.isLoading) return null;

      final isAuth =
          authState.whenOrNull(data: (user) => user != null) ?? false;
      final location = state.matchedLocation;
      final isLoggingIn =
          location == '/login' || location == InvestidorPaths.login;
      final isInvestidorCadastro = location == InvestidorPaths.cadastro;

      if (!isAuth) {
        return (isLoggingIn || isInvestidorCadastro) ? null : '/login';
      }

      final devState = _readAsyncSafely<bool>(
        ref,
        trustedDevProvider,
        false,
        cached: devCached,
      );
      final investidorState = _readAsyncSafely<InvestidorProfile?>(
        ref,
        currentInvestidorProfileProvider,
        null,
        cached: investidorCached,
      );
      final appUserState = _readAsyncSafely<AppUser?>(
        ref,
        currentAppUserProvider,
        null,
        cached: appUserCached,
      );

      final isLoading =
          devState.isLoading ||
          investidorState.isLoading ||
          appUserState.isLoading;
      if (isLoading) return null;

      final isDev = devState.whenOrNull(data: (value) => value) == true;

      if (!isDev && investidorState.hasError) {
        if (location.startsWith('/investidor/') && !isLoggingIn) {
          return null;
        }
        return InvestidorPaths.aguardando;
      }

      final investidorProfile = investidorState.whenOrNull(
        data: (profile) => profile,
      );

      if (investidorProfile != null && !isDev) {
        if (investidorProfile.statusAprovacao != StatusAprovacao.aprovado) {
          return location == InvestidorPaths.aguardando
              ? null
              : InvestidorPaths.aguardando;
        }

        final isRestrictedOrAuthRoute =
            isLoggingIn ||
            isInvestidorCadastro ||
            location == InvestidorPaths.aguardando ||
            location == '/' ||
            location.startsWith('/construtoras') ||
            location == '/construtora' ||
            location.startsWith('/construtora/') ||
            location.startsWith('/admin') ||
            location.startsWith('/dev');
        if (isRestrictedOrAuthRoute) {
          return InvestidorPaths.dashboard;
        }
        return null;
      }

      final appUser = appUserState.whenOrNull(data: (u) => u);
      if (!isDev &&
          investidorProfile == null &&
          appUser?.globalRole == 'investidor') {
        if (isInvestidorCadastro) {
          return null;
        }
        return location == InvestidorPaths.aguardando
            ? null
            : InvestidorPaths.aguardando;
      }

      if (!isDev && isInvestidorCadastro && investidorProfile == null) {
        return null;
      }

      if (isLoggingIn) {
        return '/';
      }

      if (state.uri.path == '/construtora' ||
          state.uri.path.startsWith('/construtora/')) {
        final newUri = state.uri.replace(
          path: state.uri.path.replaceFirst(
            RegExp(r'^/construtora'),
            '/construtoras',
          ),
        );
        return newUri.toString();
      }

      if (location.startsWith('/dev')) {
        if (!isDev) {
          return '/';
        }
      }

      return null;
    },
    routes: [
      ...authRoutes,
      ...devRoutes,
      ...construtoraRoutes, // Modificado internamente
      ...investidorRoutes,
    ],
  );

  ref.onDispose(() {
    refreshNotifier.dispose();
    router.dispose();
  });

  return router;
});
