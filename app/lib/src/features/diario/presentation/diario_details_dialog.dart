import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../design_system/sigo_theme.dart';
import '../data/diario_repository.dart';
import '../domain/diario.dart';

class DiarioDetailsDialog extends ConsumerWidget {
  final DiarioObra diario;

  const DiarioDetailsDialog({super.key, required this.diario});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sigo = context.sigoTheme;
    final dateFormat = DateFormat('dd/MM/yyyy');
    final formattedDate = dateFormat.format(diario.date);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 650, maxHeight: 750),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'RDO — $formattedDate',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: sigo.inkPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: sigo.inkSecondary),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const Divider(),
              Expanded(
                child: ListView(
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.wb_sunny_outlined,
                          size: 20,
                          color: sigo.inkSecondary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Condição do tempo: ${diario.weather.name}',
                          style: TextStyle(
                            fontWeight: FontWeight.w500,
                            color: sigo.inkPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (diario.efetivo.isNotEmpty) ...[
                      Text(
                        'Efetivo no canteiro:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: sigo.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: diario.efetivo.map((e) {
                          return Chip(
                            label: Text(
                              '${e.role}: ${e.count}',
                              style: TextStyle(
                                color: sigo.inkPrimary,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            backgroundColor: sigo.surfaceElevated,
                            side: BorderSide(color: sigo.borderHairline),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (diario.observacoes.isNotEmpty) ...[
                      Text(
                        'Observações:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: sigo.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: sigo.surfaceElevated,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: sigo.borderHairline),
                        ),
                        child: Text(
                          diario.observacoes,
                          style: TextStyle(color: sigo.inkPrimary),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    Row(
                      children: [
                        Icon(
                          Icons.photo_library_outlined,
                          size: 20,
                          color: sigo.inkSecondary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Fotos e Evidências (${diario.photoUrls.length}):',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: sigo.inkPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (diario.photoUrls.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8.0),
                        child: Text(
                          'Nenhuma foto anexada a este diário.',
                          style: TextStyle(color: sigo.inkSecondary),
                        ),
                      )
                    else
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              crossAxisSpacing: 8,
                              mainAxisSpacing: 8,
                              childAspectRatio: 1,
                            ),
                        itemCount: diario.photoUrls.length,
                        itemBuilder: (context, index) {
                          final photoRef = diario.photoUrls[index];
                          return _PhotoThumbnailCard(
                            photoRef: photoRef,
                            index: index + 1,
                          );
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhotoThumbnailCard extends ConsumerWidget {
  final String photoRef;
  final int index;

  const _PhotoThumbnailCard({required this.photoRef, required this.index});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sigo = context.sigoTheme;
    final repo = ref.watch(diarioRepositoryProvider);

    return FutureBuilder<Uint8List?>(
      future: repo.readPhoto(photoRef),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            decoration: BoxDecoration(
              color: sigo.surfaceElevated,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: sigo.borderHairline),
            ),
            child: const Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }

        if (snapshot.hasError || !snapshot.hasData || snapshot.data == null) {
          return Container(
            decoration: BoxDecoration(
              color: sigo.lotDelayedBg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: sigo.danger.withValues(alpha: 0.35)),
            ),
            padding: const EdgeInsets.all(4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.broken_image_outlined,
                  color: sigo.lotDelayedInk,
                  size: 24,
                ),
                const SizedBox(height: 2),
                Text(
                  'Erro ao carregar',
                  style: TextStyle(
                    fontSize: 10,
                    color: sigo.lotDelayedInk,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        final bytes = snapshot.data!;
        return InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () {
            _showFullScreenPhoto(context, bytes, index);
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.memory(bytes, fit: BoxFit.cover),
                Positioned(
                  bottom: 4,
                  right: 4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: sigo.sidebar.withValues(alpha: 0.78),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '#$index',
                      style: TextStyle(
                        color: sigo.sidebarInk,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showFullScreenPhoto(
    BuildContext context,
    Uint8List bytes,
    int photoIndex,
  ) {
    final sigo = context.sigoTheme;
    showDialog(
      context: context,
      builder: (dialogCtx) => Dialog(
        backgroundColor: sigo.surfaceBase.withValues(alpha: 0),
        elevation: 0,
        shape: const RoundedRectangleBorder(),
        insetPadding: const EdgeInsets.all(12),
        child: Stack(
          alignment: Alignment.center,
          children: [
            InteractiveViewer(
              maxScale: 4.0,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.memory(bytes, fit: BoxFit.contain),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: CircleAvatar(
                backgroundColor: sigo.sidebar.withValues(alpha: 0.78),
                child: IconButton(
                  icon: Icon(Icons.close, color: sigo.sidebarInk),
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
