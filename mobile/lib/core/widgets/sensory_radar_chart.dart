import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class RadarSeries {
  final String label;
  final Color color;
  final List<double> values; // 6 axes, scale 0..5

  const RadarSeries({
    required this.label,
    required this.color,
    required this.values,
  });
}

/// Graphique Radar sensoriel 6 axes aux couleurs MATYKA (0 à 5).
class SensoryRadarChart extends StatelessWidget {
  static const List<String> defaultAxes = [
    'Global',
    'Arôme',
    'Goût',
    'Piquant',
    'Visuel',
    'Texture',
  ];

  final List<RadarSeries> series;
  final double size;

  const SensoryRadarChart({
    super.key,
    required this.series,
    this.size = 240,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: size + 48,
          height: size + 24,
          child: CustomPaint(
            painter: _RadarPainter(
              axes: defaultAxes,
              series: series,
            ),
          ),
        ),
        if (series.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: series
                .map(
                  (s) => Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: s.color,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        s.label,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.espresso,
                        ),
                      ),
                    ],
                  ),
                )
                .toList(),
          ),
        ],
      ],
    );
  }
}

class _RadarPainter extends CustomPainter {
  final List<String> axes;
  final List<RadarSeries> series;

  _RadarPainter({required this.axes, required this.series});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) * 0.36;
    final count = axes.length;
    final angleStep = (2 * math.pi) / count;

    final gridPaint = Paint()
      ..color = AppTheme.matykaGold.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    // 5 concentric rings (1..5)
    for (int level = 1; level <= 5; level++) {
      final r = radius * (level / 5.0);
      final path = Path();
      for (int i = 0; i < count; i++) {
        final angle = -math.pi / 2 + i * angleStep;
        final pt = Offset(center.dx + r * math.cos(angle), center.dy + r * math.sin(angle));
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();
      canvas.drawPath(path, gridPaint);
    }

    // Spokes + Axis labels
    for (int i = 0; i < count; i++) {
      final angle = -math.pi / 2 + i * angleStep;
      final end = Offset(center.dx + radius * math.cos(angle), center.dy + radius * math.sin(angle));
      canvas.drawLine(center, end, gridPaint);

      final labelOffset = Offset(
        center.dx + (radius + 22) * math.cos(angle),
        center.dy + (radius + 22) * math.sin(angle),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: axes[i],
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: AppTheme.espresso,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(labelOffset.dx - tp.width / 2, labelOffset.dy - tp.height / 2));
    }

    // Series polygons
    for (final s in series) {
      if (s.values.length < count) continue;
      final fillPaint = Paint()
        ..color = s.color.withValues(alpha: 0.20)
        ..style = PaintingStyle.fill;
      final strokePaint = Paint()
        ..color = s.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4;
      final dotPaint = Paint()
        ..color = s.color
        ..style = PaintingStyle.fill;

      final path = Path();
      final points = <Offset>[];
      for (int i = 0; i < count; i++) {
        final v = s.values[i].clamp(0.0, 5.0);
        final r = radius * (v / 5.0);
        final angle = -math.pi / 2 + i * angleStep;
        final pt = Offset(center.dx + r * math.cos(angle), center.dy + r * math.sin(angle));
        points.add(pt);
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();
      canvas.drawPath(path, fillPaint);
      canvas.drawPath(path, strokePaint);
      for (final pt in points) {
        canvas.drawCircle(pt, 3.8, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RadarPainter oldDelegate) => oldDelegate.series != series;
}
