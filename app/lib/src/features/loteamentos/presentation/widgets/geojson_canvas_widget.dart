import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../../design_system/sigo_theme.dart';

class GeojsonCanvasWidget extends StatefulWidget {
  final Map<String, dynamic> geojsonData;
  final int? selectedFeatureIndex;
  final ValueChanged<int>? onFeatureTap;

  const GeojsonCanvasWidget({
    super.key,
    required this.geojsonData,
    this.selectedFeatureIndex,
    this.onFeatureTap,
  });

  @override
  State<GeojsonCanvasWidget> createState() => _GeojsonCanvasWidgetState();
}

class _GeojsonCanvasWidgetState extends State<GeojsonCanvasWidget> {
  List<Path> _cachedPaths = [];
  double _width = 0;
  double _height = 0;
  List<dynamic> _features = [];

  @override
  void initState() {
    super.initState();
    _computePaths();
  }

  @override
  void didUpdateWidget(covariant GeojsonCanvasWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.geojsonData != widget.geojsonData) {
      _computePaths();
    }
  }

  Map<String, dynamic>? _geometryOf(dynamic feature) {
    if (feature is! Map) return null;
    final raw = feature['geometry'];
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    if (raw is String) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
        debugPrint(
          'Geometria inválida: geometry String não decodifica para um objeto',
        );
      } catch (error) {
        debugPrint(
          'Geometria inválida: falha ao decodificar geometry String ($error)',
        );
      }
    }
    return null;
  }

  void _computePaths() {
    _features = widget.geojsonData['features'] as List<dynamic>? ?? [];
    double minX = double.infinity, minY = double.infinity;
    double maxX = double.negativeInfinity, maxY = double.negativeInfinity;

    void processRing(List<dynamic> ring) {
      for (final point in ring) {
        final x = (point[0] as num).toDouble();
        final y = (point[1] as num).toDouble();
        if (x < minX) minX = x;
        if (y < minY) minY = y;
        if (x > maxX) maxX = x;
        if (y > maxY) maxY = y;
      }
    }

    for (final feature in _features) {
      final geometry = _geometryOf(feature);
      if (geometry == null) {
        debugPrint('Geometria inválida: geometry is null para feature');
        continue;
      }

      final type = geometry['type'];
      final rawCoords = geometry['coordinates'];
      if (rawCoords is! List || rawCoords.isEmpty) {
        debugPrint(
          'Geometria inválida: coordinates ausente, não-lista ou vazia para feature',
        );
        continue;
      }
      final coords = rawCoords;

      if (type == 'Polygon') {
        for (final ring in coords) {
          processRing(ring as List<dynamic>);
        }
      } else if (type == 'MultiPolygon') {
        for (final poly in coords) {
          final polyCoords = poly as List<dynamic>;
          for (final ring in polyCoords) {
            processRing(ring as List<dynamic>);
          }
        }
      }
    }

    if (minX == double.infinity) {
      _width = 0;
      _height = 0;
      _cachedPaths = [];
      return;
    }

    _width = maxX - minX;
    _height = maxY - minY;
    
    final offset = Offset(-minX, -minY);
    _cachedPaths = _features.map((feature) {
      final path = Path();
      path.fillType = PathFillType.evenOdd;
      final geometry = _geometryOf(feature);
      if (geometry == null) return path;
      final type = geometry['type'];
      final rawCoords = geometry['coordinates'];
      if (rawCoords is! List || rawCoords.isEmpty) {
        debugPrint(
          'Geometria inválida: coordinates ausente, não-lista ou vazia para feature',
        );
        return path;
      }
      final coords = rawCoords;

      void addRing(List<dynamic> ring) {
        bool first = true;
        for (final point in ring) {
          final x = (point[0] as num).toDouble() + offset.dx;
          final y = (point[1] as num).toDouble() + offset.dy;
          if (first) {
            path.moveTo(x, y);
            first = false;
          } else {
            path.lineTo(x, y);
          }
        }
        path.close();
      }

      if (type == 'Polygon') {
        for (final ring in coords) {
          addRing(ring as List<dynamic>);
        }
      } else if (type == 'MultiPolygon') {
        for (final poly in coords) {
          final polyCoords = poly as List<dynamic>;
          for (final ring in polyCoords) {
            addRing(ring as List<dynamic>);
          }
        }
      }
      return path;
    }).toList();
  }

  List<int> _getDrawOrder() {
    List<int> order = List.generate(_features.length, (i) => i);
    order.sort((a, b) {
      final tipoA = _features[a]['properties']?['tipo'] ?? '';
      final tipoB = _features[b]['properties']?['tipo'] ?? '';
      if (tipoA == 'quadra' && tipoB != 'quadra') return -1;
      if (tipoA != 'quadra' && tipoB == 'quadra') return 1;
      return a.compareTo(b);
    });
    return order;
  }

  @override
  Widget build(BuildContext context) {
    final sigo = context.sigoTheme;
    if (_width == 0 && _height == 0) {
      return ColoredBox(
        color: sigo.surfaceBase,
        child: Center(
          child: Text(
            'Canvas vazio (sem coordenadas válidas).',
            style: TextStyle(color: sigo.inkSecondary),
          ),
        ),
      );
    }

    final drawOrder = _getDrawOrder();

    return ColoredBox(
      color: sigo.surfaceBase,
      child: InteractiveViewer(
        boundaryMargin: const EdgeInsets.all(double.infinity),
        minScale: 0.1,
        maxScale: 10.0,
        constrained: false, // permite mover livremente em tela infinita
        child: GestureDetector(
          onTapUp: (details) {
            if (widget.onFeatureTap == null) return;
            final localPosition = details.localPosition;
            for (int i in drawOrder.reversed) {
              if (_cachedPaths[i].contains(localPosition)) {
                widget.onFeatureTap!(i);
                return;
              }
            }
            // Tap fora
            widget.onFeatureTap!(-1);
          },
          child: CustomPaint(
            size: Size(_width, _height), // Tamanho original exato mapeado em 0..width, 0..height
            painter: GeojsonPainter(
              features: _features,
              paths: _cachedPaths,
              drawOrder: drawOrder,
              sigo: sigo,
              selectedFeatureIndex: widget.selectedFeatureIndex,
            ),
          ),
        ),
      ),
    );
  }
}

class GeojsonPainter extends CustomPainter {
  final List<dynamic> features;
  final List<Path> paths;
  final List<int> drawOrder;
  final int? selectedFeatureIndex;
  final SigoThemeExtension sigo;

  GeojsonPainter({
    required this.features,
    required this.paths,
    required this.drawOrder,
    required this.sigo,
    this.selectedFeatureIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (int i in drawOrder) {
      final feature = features[i];
      final path = paths[i];
      final isSelected = i == selectedFeatureIndex;
      final properties = feature['properties'] as Map<String, dynamic>? ?? {};
      final status = properties['status'] as String?;

      // Cor de preenchimento baseada no status
      Color fillColor = sigo.inkDisabled.withValues(alpha: 0.45); // unknown
      if (status == 'resolvido') {
        fillColor = sigo.lotOnTimeInk.withValues(alpha: 0.45);
      } else if (status == 'ambiguo') {
        fillColor = sigo.lotPausedInk.withValues(alpha: 0.45);
      }

      final paint = Paint()
        ..style = PaintingStyle.fill
        ..color = fillColor;
      
      canvas.drawPath(path, paint);

      // Borda
      final strokePaint = Paint()
        ..style = PaintingStyle.stroke
        ..color = isSelected ? sigo.actionBlue : sigo.inkPrimary
        ..strokeWidth = isSelected ? 2.0 : 0.5; // Destaque visual
      
      canvas.drawPath(path, strokePaint);
    }
  }

  @override
  bool shouldRepaint(covariant GeojsonPainter oldDelegate) {
    return oldDelegate.selectedFeatureIndex != selectedFeatureIndex ||
        oldDelegate.features != features ||
        oldDelegate.drawOrder != drawOrder ||
        oldDelegate.sigo != sigo;
  }
}
