import 'dart:convert';

class Stroke {
  Stroke({required this.color, required this.width, List<int>? points})
    : points = points ?? [];

  final int color;
  final int width;
  final List<int> points;

  Map<String, Object?> toJson() => {'c': color, 'w': width, 'p': points};
}

String encodeStrokes(List<Stroke> strokes) =>
    jsonEncode([for (final s in strokes) s.toJson()]);

List<Stroke> decodeStrokes(String source) {
  try {
    final data = jsonDecode(source);
    if (data is! List) return [];
    final result = <Stroke>[];
    for (final item in data) {
      if (item is! Map) continue;
      final c = item['c'];
      final w = item['w'];
      final p = item['p'];
      if (c is! num || w is! num || p is! List) continue;
      final points = [
        for (final v in p)
          if (v is num) v.toInt(),
      ];
      if (points.length < 2) continue;
      result.add(
        Stroke(
          color: c.toInt(),
          width: w.toInt(),
          points: points.sublist(0, points.length - points.length % 2),
        ),
      );
    }
    return result;
  } catch (_) {
    return [];
  }
}
