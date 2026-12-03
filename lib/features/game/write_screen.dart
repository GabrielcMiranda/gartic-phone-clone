import 'package:flutter/material.dart';

import '../../models/room.dart';
import '../drawing/drawing_canvas.dart';

const int maxTextLength = 80;

class WriteScreen extends StatefulWidget {
  const WriteScreen({
    super.key,
    this.previous,
    required this.onChanged,
    required this.onSubmit,
  });

  final Entry? previous;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmit;

  @override
  State<WriteScreen> createState() => _WriteScreenState();
}

class _WriteScreenState extends State<WriteScreen> {
  final _controller = TextEditingController();
  bool _sent = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (_sent || text.isEmpty) return;
    setState(() => _sent = true);
    widget.onSubmit(text);
  }

  @override
  Widget build(BuildContext context) {
    final previous = widget.previous;
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (previous == null)
                  Text(
                    'Escreva uma frase',
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  )
                else ...[
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 320),
                      child: DrawingView(content: previous.content),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'O que é isto?',
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: 16),
                TextField(
                  controller: _controller,
                  enabled: !_sent,
                  maxLength: maxTextLength,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: widget.onChanged,
                  onSubmitted: (_) => _submit(),
                  decoration: const InputDecoration(hintText: 'Digite aqui'),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _sent ? null : _submit,
                  child: const Text('Pronto'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
