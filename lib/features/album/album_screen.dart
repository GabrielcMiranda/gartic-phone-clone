import 'package:flutter/material.dart';

import '../../models/room.dart';
import '../drawing/drawing_canvas.dart';

class AlbumScreen extends StatelessWidget {
  const AlbumScreen({
    super.key,
    required this.room,
    required this.uid,
    required this.onNext,
    required this.onPlayAgain,
    required this.onLeave,
  });

  final Room room;
  final String uid;
  final VoidCallback onNext;
  final VoidCallback onPlayAgain;
  final VoidCallback onLeave;

  String _authorName(String id) {
    for (final p in room.players) {
      if (p.id == id) return p.name;
    }
    return 'Jogador que saiu';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isHost = room.hostId == uid;
    final chains = room.order.length;
    final isLast = room.albumChain >= chains - 1;
    final rounds = room.entries[room.albumChain] ?? const <int, Entry>{};
    final keys = rounds.keys.toList()..sort();
    return Scaffold(
      appBar: AppBar(
        title: Text('Álbum ${room.albumChain + 1} de $chains'),
        automaticallyImplyLeading: false,
        actions: [TextButton(onPressed: onLeave, child: const Text('Sair'))],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  for (final k in keys)
                    Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              _authorName(rounds[k]!.authorId),
                              style: theme.textTheme.labelLarge,
                            ),
                            const SizedBox(height: 8),
                            if (rounds[k]!.type == EntryType.drawing)
                              Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 320,
                                  ),
                                  child: DrawingView(
                                    content: rounds[k]!.content,
                                  ),
                                ),
                              )
                            else
                              Text(
                                rounds[k]!.content,
                                style: theme.textTheme.titleMedium,
                              ),
                          ],
                        ),
                      ),
                    ),
                  if (isLast)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        'Fim de jogo!',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall,
                      ),
                    ),
                ],
              ),
            ),
            if (isHost)
              Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton(
                  onPressed: isLast ? onPlayAgain : onNext,
                  child: Text(isLast ? 'Jogar de novo' : 'Próxima'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
