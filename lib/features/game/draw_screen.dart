import 'package:flutter/material.dart';

import '../../models/room.dart';
import '../drawing/drawing_canvas.dart';
import '../drawing/stroke.dart';

const List<int> drawingColors = [
  0xFF1B1B1F,
  0xFFD32F2F,
  0xFFF57C00,
  0xFFFBC02D,
  0xFF388E3C,
  0xFF1976D2,
  0xFF7B1FA2,
  0xFF795548,
];

const List<int> drawingWidths = [3, 6, 12];

class DrawScreen extends StatefulWidget {
  const DrawScreen({
    super.key,
    required this.previous,
    required this.onChanged,
    required this.onSubmit,
  });

  final Entry previous;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmit;

  @override
  State<DrawScreen> createState() => _DrawScreenState();
}

class _DrawScreenState extends State<DrawScreen> {
  final _controller = DrawingController();
  bool _sent = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_notify);
  }

  @override
  void dispose() {
    _controller.removeListener(_notify);
    _controller.dispose();
    super.dispose();
  }

  void _notify() => widget.onChanged(encodeStrokes(_controller.strokes));

  void _submit() {
    if (_sent) return;
    setState(() => _sent = true);
    widget.onSubmit(encodeStrokes(_controller.strokes));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.previous.content,
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: IgnorePointer(
                  ignoring: _sent,
                  child: DrawingCanvas(controller: _controller),
                ),
              ),
            ),
            const SizedBox(height: 12),
            ListenableBuilder(
              listenable: _controller,
              builder: (context, _) => Column(
                children: [
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final c in drawingColors)
                        GestureDetector(
                          key: ValueKey('color-$c'),
                          onTap: () => _controller.setColor(c),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: Color(c),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _controller.color == c
                                    ? scheme.primary
                                    : scheme.outline,
                                width: _controller.color == c ? 3 : 1,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (final w in drawingWidths)
                        GestureDetector(
                          key: ValueKey('width-$w'),
                          onTap: () => _controller.setWidth(w),
                          child: Container(
                            width: 40,
                            height: 40,
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _controller.width == w
                                    ? scheme.primary
                                    : scheme.outline,
                                width: _controller.width == w ? 2 : 1,
                              ),
                            ),
                            child: Container(
                              width: w + 4,
                              height: w + 4,
                              decoration: BoxDecoration(
                                color: scheme.onSurface,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ),
                      IconButton(
                        tooltip: 'Desfazer',
                        onPressed: _sent ? null : _controller.undo,
                        icon: const Icon(Icons.undo),
                      ),
                      IconButton(
                        tooltip: 'Limpar',
                        onPressed: _sent ? null : _controller.clear,
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _sent ? null : _submit,
              child: const Text('Pronto'),
            ),
          ],
        ),
      ),
    );
  }
}
