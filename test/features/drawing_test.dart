import 'package:casseb_phone/features/drawing/drawing_canvas.dart';
import 'package:casseb_phone/features/drawing/stroke.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('codifica e decodifica o mesmo desenho', () {
    final strokes = [
      Stroke(color: 0xFF112233, width: 6, points: [1, 2, 30, 40]),
      Stroke(color: 0xFF000000, width: 2, points: [500, 500]),
    ];
    final decoded = decodeStrokes(encodeStrokes(strokes));
    expect(decoded.length, 2);
    expect(decoded[0].color, 0xFF112233);
    expect(decoded[0].width, 6);
    expect(decoded[0].points, [1, 2, 30, 40]);
    expect(decoded[1].points, [500, 500]);
  });

  test('texto inválido devolve lista vazia', () {
    expect(decodeStrokes('não é json'), isEmpty);
    expect(decodeStrokes('{"a":1}'), isEmpty);
    expect(decodeStrokes(''), isEmpty);
  });

  test('ponto a menos de 4 unidades do anterior é ignorado', () {
    final c = DrawingController();
    c.startStroke(const Offset(100, 100));
    c.addPoint(const Offset(102, 101));
    c.addPoint(const Offset(110, 100));
    c.endStroke();
    expect(c.strokes.single.points, [100, 100, 110, 100]);
  });

  test('posições fora do quadro vão para a borda', () {
    final c = DrawingController();
    c.startStroke(const Offset(-50, 2000));
    c.endStroke();
    expect(c.strokes.single.points, [0, 1000]);
  });

  test('acima de 5000 pontos novos pontos são ignorados', () {
    final c = DrawingController();
    for (var i = 0; i < 6000; i++) {
      c.startStroke(
        Offset((i * 7 % 1000).toDouble(), (i * 13 % 1000).toDouble()),
      );
      c.endStroke();
    }
    final total = c.strokes.fold<int>(0, (s, e) => s + e.points.length ~/ 2);
    expect(total, 5000);
  });

  test('undo tira o último traço e clear tira todos', () {
    final c = DrawingController();
    c.startStroke(const Offset(10, 10));
    c.endStroke();
    c.startStroke(const Offset(500, 500));
    c.endStroke();
    c.undo();
    expect(c.strokes.length, 1);
    c.clear();
    expect(c.strokes, isEmpty);
  });

  test('um toque simples vira um ponto visível', () {
    final c = DrawingController();
    c.startStroke(const Offset(300, 300));
    c.endStroke();
    expect(c.strokes.single.points, [300, 300]);
  });
}
