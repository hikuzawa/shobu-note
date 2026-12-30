import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../services/record_store.dart';
import '../theme/app_theme.dart';

class CumulativeTrendChart extends StatelessWidget {
  const CumulativeTrendChart({
    super.key,
    required this.points,
    required this.isEn,
  });

  final List<TrendPoint> points;
  final bool isEn;

  @override
  Widget build(BuildContext context) {
    final c = ShobuColors.of(context);
    if (points.isEmpty) {
      return SizedBox(
        height: 140,
        child: Center(
          child: Text(
            isEn ? 'Not enough data yet' : 'データが増えると推移グラフが表示されます',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12.5, color: c.textSecondary),
          ),
        ),
      );
    }
    final latest = points.last.cumulativeNet;
    final lineColor = latest >= 0 ? c.win : c.loss;

    return Column(
      children: [
        SizedBox(
          height: 150,
          width: double.infinity,
          child: CustomPaint(
            painter: _TrendPainter(
              points: points,
              lineColor: lineColor,
              gridColor: c.border,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: _axisLabels(c),
        ),
      ],
    );
  }

  List<Widget> _axisLabels(ShobuColors c) {
    if (points.length == 1) {
      return [
        Text(
          '${points.first.date.month}/${points.first.date.day}',
          maxLines: 1,
          softWrap: false,
          style: TextStyle(fontSize: 10.5, color: c.textSecondary),
        ),
      ];
    }
    final indices = <int>{
      0,
      points.length ~/ 2,
      points.length - 1,
    }.toList()
      ..sort();
    return [
      for (final idx in indices)
        Text(
          '${points[idx].date.month}/${points[idx].date.day}',
          maxLines: 1,
          softWrap: false,
          style: TextStyle(fontSize: 10.5, color: c.textSecondary),
        ),
    ];
  }
}

class _TrendPainter extends CustomPainter {
  const _TrendPainter({
    required this.points,
    required this.lineColor,
    required this.gridColor,
  });

  final List<TrendPoint> points;
  final Color lineColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty || size.width <= 0 || size.height <= 0) return;

    var minVal = 0.0;
    var maxVal = 0.0;
    for (final p in points) {
      final v = p.cumulativeNet.toDouble();
      minVal = math.min(minVal, v);
      maxVal = math.max(maxVal, v);
    }
    if ((maxVal - minVal).abs() < 1) {
      maxVal += 1000;
      minVal -= 1000;
    }
    final range = maxVal - minVal;
    const padTop = 10.0;
    const padBottom = 10.0;
    final usableH = size.height - padTop - padBottom;

    double yFor(double val) =>
        padTop + usableH - ((val - minVal) / range) * usableH;

    // Horizontal grid lines & zero baseline
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = padTop + usableH * (i / 3);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final zeroY = yFor(0);
    final zeroPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.9)
      ..strokeWidth = 1.4;
    canvas.drawLine(Offset(0, zeroY), Offset(size.width, zeroY), zeroPaint);

    final coords = <Offset>[];
    final denom = points.length > 1 ? points.length - 1 : 1;
    for (var i = 0; i < points.length; i++) {
      final x = points.length == 1 ? size.width / 2 : (i / denom) * size.width;
      final y = yFor(points[i].cumulativeNet.toDouble());
      coords.add(Offset(x, y));
    }

    if (coords.length >= 2) {
      final linePath = Path()..moveTo(coords.first.dx, coords.first.dy);
      for (var i = 1; i < coords.length; i++) {
        linePath.lineTo(coords[i].dx, coords[i].dy);
      }

      final fillPath = Path.from(linePath)
        ..lineTo(coords.last.dx, zeroY)
        ..lineTo(coords.first.dx, zeroY)
        ..close();

      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            lineColor.withValues(alpha: 0.22),
            lineColor.withValues(alpha: 0.02),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
      canvas.drawPath(fillPath, fillPaint);

      final strokePaint = Paint()
        ..color = lineColor
        ..strokeWidth = 2.6
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(linePath, strokePaint);
    }

    final dotPaint = Paint()..color = lineColor;
    canvas.drawCircle(coords.last, 4.5, dotPaint);
  }

  @override
  bool shouldRepaint(covariant _TrendPainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.lineColor != lineColor;
}
