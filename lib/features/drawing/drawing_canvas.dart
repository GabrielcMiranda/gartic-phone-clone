import 'package:flutter/material.dart';

import '../../core/theme.dart';

import 'stroke.dart';

const int canvasSize = 1000;
const int minPointDistance = 4;
const int maxTotalPoints = 5000;

class DrawingController extends ChangeNotifier {
  final List<Stroke> _strokes = [];
  Stroke? _current;
  int _totalPoints = 0;

  int color = 0xFF1B1B1F;
  int width = 6;

  List<Stroke> get strokes => List.unmodifiable(_strokes);

  void setColor(int value) {
    color = value;
    notifyListeners();
  }

  void setWidth(int value) {
    width = value;
    notifyListeners();
  }

  int _clamp(double v) => v.round().clamp(0, canvasSize);

  void startStroke(Offset position) {
    final stroke = Stroke(color: color, width: width);
    _current = stroke;
    _strokes.add(stroke);
    _append(stroke, position);
    notifyListeners();
  }

  void addPoint(Offset position) {
    final stroke = _current;
    if (stroke == null) return;
    final x = _clamp(position.dx);
    final y = _clamp(position.dy);
    final n = stroke.points.length;
    if (n >= 2) {
      final dx = x - stroke.points[n - 2];
      final dy = y - stroke.points[n - 1];
      if (dx * dx + dy * dy < minPointDistance * minPointDistance) return;
    }
    _append(stroke, position);
    notifyListeners();
  }

  void endStroke() {
    final stroke = _current;
    _current = null;
    if (stroke != null && stroke.points.isEmpty) _strokes.remove(stroke);
    notifyListeners();
  }

  void undo() {
    if (_strokes.isEmpty) return;
    final removed = _strokes.removeLast();
    _totalPoints -= removed.points.length ~/ 2;
    _current = null;
    notifyListeners();
  }

  void clear() {
    _strokes.clear();
    _totalPoints = 0;
    _current = null;
    notifyListeners();
  }

  void _append(Stroke stroke, Offset position) {
    if (_totalPoints >= maxTotalPoints) return;
    stroke.points
      ..add(_clamp(position.dx))
      ..add(_clamp(position.dy));
    _totalPoints++;
  }
}

void paintStrokes(Canvas canvas, Size size, List<Stroke> strokes) {
  final scale = size.width / canvasSize;
  for (final s in strokes) {
    final paint = Paint()
      ..color = Color(s.color)
      ..strokeWidth = s.width * scale * 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final pts = s.points;
    if (pts.length < 4) {
      if (pts.length >= 2) {
        canvas.drawCircle(
          Offset(pts[0] * scale, pts[1] * scale),
          paint.strokeWidth / 2,
          Paint()..color = paint.color,
        );
      }
      continue;
    }
    final path = Path()..moveTo(pts[0] * scale, pts[1] * scale);
    for (var i = 2; i + 1 < pts.length; i += 2) {
      path.lineTo(pts[i] * scale, pts[i + 1] * scale);
    }
    canvas.drawPath(path, paint);
  }
}

class _ListPainter extends CustomPainter {
  _ListPainter(this.controller) : super(repaint: controller);

  final DrawingController controller;

  @override
  void paint(Canvas canvas, Size size) =>
      paintStrokes(canvas, size, controller.strokes);

  @override
  bool shouldRepaint(covariant _ListPainter oldDelegate) => true;
}

class _StaticPainter extends CustomPainter {
  _StaticPainter(this.strokes);

  final List<Stroke> strokes;

  @override
  void paint(Canvas canvas, Size size) => paintStrokes(canvas, size, strokes);

  @override
  bool shouldRepaint(covariant _StaticPainter oldDelegate) =>
      oldDelegate.strokes != strokes;
}

class DrawingCanvas extends StatelessWidget {
  const DrawingCanvas({super.key, required this.controller});

  final DrawingController controller;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final side = constraints.biggest.shortestSide;
          Offset toCanvas(Offset p) =>
              Offset(p.dx / side * canvasSize, p.dy / side * canvasSize);
          return DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.canvas,
              border: Border.all(color: Theme.of(context).colorScheme.outline),
            ),
            child: ClipRect(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanStart: (d) =>
                    controller.startStroke(toCanvas(d.localPosition)),
                onPanUpdate: (d) =>
                    controller.addPoint(toCanvas(d.localPosition)),
                onPanEnd: (_) => controller.endStroke(),
                onPanCancel: controller.endStroke,
                onTapUp: (d) {
                  controller.startStroke(toCanvas(d.localPosition));
                  controller.endStroke();
                },
                child: CustomPaint(
                  painter: _ListPainter(controller),
                  size: Size.square(side),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class DrawingView extends StatelessWidget {
  const DrawingView({super.key, required this.content});

  final String content;

  @override
  Widget build(BuildContext context) {
    final strokes = decodeStrokes(content);
    return AspectRatio(
      aspectRatio: 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.canvas,
          border: Border.all(color: Theme.of(context).colorScheme.outline),
        ),
        child: ClipRect(
          child: CustomPaint(
            painter: _StaticPainter(strokes),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }
}
