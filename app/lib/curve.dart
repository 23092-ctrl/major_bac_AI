// The curve of a function (and its tangent), drawn from points computed by the engine.
// The view keeps the bulk of the curve (asymptotes would otherwise flatten everything) and
// cuts the line where f is undefined or jumps.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'engine.dart';

class CurveView extends StatefulWidget {
  const CurveView({super.key, required this.engine, required this.functions});
  final Engine engine;

  /// Functions of x to draw (the first one is the main curve).
  final List<String> functions;

  @override
  State<CurveView> createState() => _CurveViewState();
}

class _CurveViewState extends State<CurveView> {
  List<List<(double, double?)>>? _series;
  static const lo = -6.0, hi = 6.0;

  @override
  void initState() {
    super.initState();
    Future.wait(widget.functions.map((f) => widget.engine.plot(f, lo, hi))).then((s) {
      if (mounted) setState(() => _series = s);
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final s = _series;
    if (s == null || s.isEmpty || s.first.every((p) => p.$2 == null)) return const SizedBox.shrink();
    return Container(
      height: 220,
      margin: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(color: cs.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: cs.outlineVariant)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: CustomPaint(painter: _Painter(s, cs), size: Size.infinite),
      ),
    );
  }
}

class _Painter extends CustomPainter {
  _Painter(this.series, this.cs);
  final List<List<(double, double?)>> series;
  final ColorScheme cs;

  @override
  void paint(Canvas canvas, Size size) {
    // y range: central 90 % of the main curve's values, widened, always showing y = 0.
    final ys = series.first.map((p) => p.$2).whereType<double>().toList()..sort();
    var y0 = ys[(ys.length * 0.05).floor()], y1 = ys[((ys.length - 1) * 0.95).floor()];
    y0 = math.min(y0, 0);
    y1 = math.max(y1, 0);
    final pad = math.max((y1 - y0) * 0.25, 1.0);
    y0 -= pad;
    y1 += pad;
    const x0 = _CurveViewState.lo, x1 = _CurveViewState.hi;
    Offset at(double x, double y) => Offset((x - x0) / (x1 - x0) * size.width, size.height - (y - y0) / (y1 - y0) * size.height);

    // Grid and axes.
    final grid = Paint()..color = cs.outlineVariant.withValues(alpha: 0.5)..strokeWidth = 0.5;
    for (var gx = x0.ceil(); gx <= x1; gx++) {
      canvas.drawLine(at(gx.toDouble(), y0), at(gx.toDouble(), y1), grid);
    }
    final axis = Paint()..color = cs.onSurface.withValues(alpha: 0.7)..strokeWidth = 1.2;
    canvas.drawLine(at(x0, 0), at(x1, 0), axis);
    canvas.drawLine(at(0, y0), at(0, y1), axis);

    final colors = [cs.primary, cs.tertiary, cs.secondary];
    for (var k = 0; k < series.length; k++) {
      final paint = Paint()
        ..color = colors[k % colors.length]
        ..strokeWidth = k == 0 ? 2.6 : 1.8
        ..style = PaintingStyle.stroke;
      final path = Path();
      var pen = false;
      double? prev;
      for (final (x, y) in series[k]) {
        final ok = y != null && y > y0 - (y1 - y0) && y < y1 + (y1 - y0);
        // A jump larger than the view is an asymptote: lift the pen.
        final jump = prev != null && y != null && (y - prev).abs() > (y1 - y0) * 0.8;
        if (!ok || jump) {
          pen = false;
        }
        if (ok) {
          final o = at(x, y);
          if (pen) {
            path.lineTo(o.dx, o.dy);
          } else {
            path.moveTo(o.dx, o.dy);
            pen = true;
          }
        }
        prev = y;
      }
      canvas.drawPath(path, paint);
    }
    // Unit marks.
    final tp = TextPainter(textDirection: TextDirection.ltr);
    for (final (v, isX) in [(1.0, true), (1.0, false)]) {
      tp.text = TextSpan(text: '1', style: TextStyle(color: cs.onSurface.withValues(alpha: 0.6), fontSize: 10));
      tp.layout();
      tp.paint(canvas, isX ? at(v, 0) + const Offset(-3, 2) : at(0, v) + const Offset(4, -6));
    }
  }

  @override
  bool shouldRepaint(_Painter old) => old.series != series;
}
