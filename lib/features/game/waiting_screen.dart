import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/widgets/player_avatar.dart';
import '../../models/room.dart';

class WaitingScreen extends StatelessWidget {
  const WaitingScreen({super.key, required this.room});

  final Room room;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final delivered = <String>{
      for (final chain in room.entries.values)
        for (final e in chain.entries)
          if (e.key == room.round) e.value.authorId,
    };
    final participants = [
      for (final id in room.order)
        for (final p in room.players)
          if (p.id == id) p,
    ];
    final missing = participants.where((p) => !delivered.contains(p.id)).length;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Aguardando os outros jogadores',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              missing == 0
                  ? 'Todos entregaram'
                  : 'Faltam $missing ${missing == 1 ? 'jogador' : 'jogadores'}',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView(
                children: [
                  for (final p in participants)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        tileColor: AppColors.surface,
                        leading: PlayerAvatar(id: p.id, name: p.name),
                        title: Text(p.name),
                        trailing: Text(
                          delivered.contains(p.id)
                              ? 'Entregou'
                              : p.online
                              ? 'Escrevendo...'
                              : 'Offline',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: delivered.contains(p.id)
                                ? AppColors.online
                                : AppColors.muted,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
