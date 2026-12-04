import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/widgets/player_avatar.dart';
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
                  for (final (i, k) in keys.indexed) ...[
                    if (i > 0)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 4),
                        child: Icon(
                          Icons.arrow_downward,
                          color: AppColors.muted,
                        ),
                      ),
                    _EntryCard(
                      entry: rounds[k]!,
                      authorName: _authorName(rounds[k]!.authorId),
                    ),
                  ],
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

class _EntryCard extends StatelessWidget {
  const _EntryCard({required this.entry, required this.authorName});

  final Entry entry;
  final String authorName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDrawing = entry.type == EntryType.drawing;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                PlayerAvatar(id: entry.authorId, name: authorName, radius: 14),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(authorName, style: theme.textTheme.labelLarge),
                ),
                Icon(
                  isDrawing ? Icons.brush : Icons.edit,
                  size: 20,
                  color: AppColors.muted,
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (isDrawing)
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 320),
                  child: DrawingView(content: entry.content),
                ),
              )
            else
              Text(entry.content, style: theme.textTheme.titleMedium),
          ],
        ),
      ),
    );
  }
}
