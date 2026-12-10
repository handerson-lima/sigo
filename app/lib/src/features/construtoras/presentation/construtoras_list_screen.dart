import '../../authentication/data/user_repository.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'user_construtoras_provider.dart';
import '../../../common_widgets/sigo_layout.dart';
import '../../../design_system/sigo_theme.dart';
import '../../obras/presentation/current_permissions_provider.dart';

class ConstrutorasListScreen extends ConsumerWidget {
  const ConstrutorasListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sigo = context.sigoTheme;
    final isCompact = MediaQuery.sizeOf(context).width <= 600;
    final isDev = ref.watch(trustedDevProvider).value == true;
    final construtorasAsync = ref.watch(userConstrutorasProvider);

    return SigoLayout(
      title: 'Minhas Construtoras',
      activeRoute: '/',
      actions: [
        if (isDev) ...[
          if (isCompact)
            IconButton(
              key: const Key('dev-panel-button'),
              tooltip: 'Painel Dev',
              onPressed: () => context.go('/dev'),
              padding: EdgeInsets.zero,
              style: IconButton.styleFrom(
                backgroundColor: sigo.actionBlue,
                foregroundColor: sigo.onAccent,
                fixedSize: const Size(36, 36),
                tapTargetSize: MaterialTapTargetSize.padded,
              ),
              icon: const Icon(Icons.build, size: 18),
            )
          else
            FilledButton.icon(
              key: const Key('dev-panel-button'),
              icon: const Icon(Icons.build),
              label: const Text('Painel Dev'),
              onPressed: () => context.go('/dev'),
            ),
          const SizedBox(width: 6),
        ],
      ],
      child: construtorasAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Erro: $err')),
        data: (construtoras) {
          if (construtoras.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isDev ? 'Nenhuma construtora ativa encontrada.' : 'Você não pertence a nenhuma construtora.\nFale com o administrador.',
                    textAlign: TextAlign.center,
                  ),
                  if (isDev) ...[
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.add_business),
                      label: const Text('Gerenciar Construtoras no Painel Dev'),
                      onPressed: () => context.go('/dev/construtoras'),
                    ),
                  ],
                ],
              ),
            );
          }
          return GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 300,
              childAspectRatio: 3 / 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
            ),
            itemCount: construtoras.length,
            itemBuilder: (context, index) {
              final construtora = construtoras[index];
              return Consumer(
                builder: (context, ref, child) {
                  final cm = ref
                      .watch(construtoraPermissionProvider(construtora.id))
                      .value;
                  final canEnterLoteamentos =
                      isDev || cm?['isActive'] == true;

                  final logoUrl = construtora.logoUrl?.trim();
                  final logoUri = logoUrl != null && logoUrl.isNotEmpty
                      ? Uri.tryParse(logoUrl)
                      : null;
                  final hasLogo =
                      logoUri != null &&
                      (logoUri.scheme == 'http' || logoUri.scheme == 'https') &&
                      logoUri.host.isNotEmpty;

                  return Card(
                    key: Key('construtora-card-${construtora.id}'),
                    elevation: 4,
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () {
                        if (canEnterLoteamentos) {
                          context.go(
                            '/construtoras/${construtora.id}/loteamentos',
                          );
                        } else {
                          context.go('/construtoras/${construtora.id}');
                        }
                      },
                      child: hasLogo
                          ? Tooltip(
                              message: construtora.name,
                              excludeFromSemantics: true,
                              child: Semantics(
                                label: construtora.name,
                                excludeSemantics: true,
                                child: SizedBox.expand(
                                  child: Image.network(
                                    logoUrl!,
                                    fit: BoxFit.cover,
                                    frameBuilder:
                                        (
                                          context,
                                          child,
                                          frame,
                                          wasSynchronouslyLoaded,
                                        ) {
                                          if (wasSynchronouslyLoaded ||
                                              frame != null) {
                                            return child;
                                          }
                                          return _buildFallbackCardContent(
                                            context,
                                            sigo,
                                            construtora.name,
                                          );
                                        },
                                    errorBuilder: (context, error, stackTrace) =>
                                        _buildFallbackCardContent(
                                          context,
                                          sigo,
                                          construtora.name,
                                        ),
                                  ),
                                ),
                              ),
                            )
                          : _buildFallbackCardContent(
                              context,
                              sigo,
                              construtora.name,
                            ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildFallbackCardContent(
    BuildContext context,
    SigoThemeExtension sigo,
    String name,
  ) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Container(
          color: sigo.surfaceElevated,
          child: Center(
            child: Icon(
              Icons.business,
              size: 48,
              color: sigo.inkDisabled.withValues(alpha: 0.45),
            ),
          ),
        ),
        // Overlay escuro para garantir leitura do texto
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                sigo.sidebar.withValues(alpha: 0.0),
                sigo.sidebar.withValues(alpha: 0.9),
              ],
              stops: const [0.45, 1.0],
            ),
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 16,
          child: Text(
            name,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: sigo.sidebarInk,
              fontWeight: FontWeight.bold,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
