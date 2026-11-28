import 'package:flutter/material.dart';

/// A lightweight line chart drawn with CustomPainter (no external chart lib).
class SimpleLineChart extends StatelessWidget {
  final List<double> values;
  final Color color;
  final double? minY;
  final double? maxY;
  final String title;

  const SimpleLineChart({
    super.key,
    required this.values,
    required this.color,
    this.minY,
    this.maxY,
    this.title = '',
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _LinePainter(values: values, color: color, minY: minY, maxY: maxY),
    );
  }
}

class _LinePainter extends CustomPainter {
  final List<double> values;
  final Color color;
  final double? minY;
  final double? maxY;

  _LinePainter({required this.values, required this.color, this.minY, this.maxY});

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final mn = minY ?? values.reduce((a, b) => a < b ? a : b);
    final mx = maxY ?? values.reduce((a, b) => a > b ? a : b);
    final range = (mx - mn).abs() < 0.001 ? 1.0 : (mx - mn);

    // grid
    final gridPaint = Paint()
      ..color = Colors.grey.withValues(alpha: 0.2)
      ..strokeWidth = 1;
    for (int i = 0; i <= 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final path = Path();
    for (int i = 0; i < values.length; i++) {
      final x = values.length == 1 ? size.width / 2 : size.width * i / (values.length - 1);
      final y = size.height - ((values[i] - mn) / range) * size.height;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, paint);

    // dots
    final dotPaint = Paint()..color = color;
    for (int i = 0; i < values.length; i++) {
      final x = values.length == 1 ? size.width / 2 : size.width * i / (values.length - 1);
      final y = size.height - ((values[i] - mn) / range) * size.height;
      canvas.drawCircle(Offset(x, y), 3, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _LinePainter old) => old.values != values;
}

/// Bar chart for comparing soil1 vs soil2.
class SimpleBarChart extends StatelessWidget {
  final List<double> values;
  final List<Color> colors;
  final List<String> labels;

  const SimpleBarChart({
    super.key,
    required this.values,
    required this.colors,
    required this.labels,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _BarPainter(values: values, colors: colors, labels: labels),
    );
  }
}

class _BarPainter extends CustomPainter {
  final List<double> values;
  final List<Color> colors;
  final List<String> labels;

  _BarPainter({required this.values, required this.colors, required this.labels});

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final mx = values.reduce((a, b) => a > b ? a : b);
    final range = mx < 1 ? 1.0 : mx;
    final barWidth = size.width / (values.length * 2);
    for (int i = 0; i < values.length; i++) {
      final h = (values[i] / range) * (size.height - 20);
      final left = i * (barWidth * 2) + barWidth / 2;
      final rect = Rect.fromLTWH(left, size.height - h - 20, barWidth, h);
      final paint = Paint()..color = colors[i % colors.length];
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(6)), paint);
      // label
      final tp = TextPainter(
        text: TextSpan(text: labels[i], style: const TextStyle(fontSize: 10, color: Colors.grey)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(left, size.height - 16));
    }
  }

  @override
  bool shouldRepaint(covariant _BarPainter old) => old.values != values;
}