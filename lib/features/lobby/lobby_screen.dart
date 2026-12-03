import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/room_repository.dart';
import '../../models/room.dart';

class LobbyScreen extends StatelessWidget {
  const LobbyScreen({
    required this.room,
    required this.uid,
    required this.onStart,
    required this.onLeave,
    super.key,
  });

  final Room room;
  final String uid;
  final VoidCallback onStart;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hostId = room.hostId;
    final isHost = hostId == uid;
    final onlineCount = room.players.where((p) => p.online).length;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sala de espera'),
        automaticallyImplyLeading: false,
        actions: [TextButton(onPressed: onLeave, child: const Text('Sair'))],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            Text(
              'Código da sala',
              textAlign: TextAlign.center,
              style: theme.textTheme.labelLarge,
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SelectableText(
                  room.code,
                  style: theme.textTheme.displaySmall?.copyWith(
                    letterSpacing: 6,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  tooltip: 'Copiar código',
                  icon: const Icon(Icons.copy),
                  onPressed: () =>
                      Clipboard.setData(ClipboardData(text: room.code)),
                ),
              ],
            ),
            Text(
              'Jogadores (${room.players.length}/$maxPlayers)',
              textAlign: TextAlign.center,
            ),
            const Divider(),
            Expanded(
              child: ListView(
                children: [
                  for (final player in room.players)
                    ListTile(
                      leading: Icon(
                        Icons.circle,
                        size: 12,
                        color: player.online
                            ? Colors.green
                            : theme.disabledColor,
                      ),
                      title: Text(player.name),
                      subtitle: player.online ? null : const Text('Offline'),
                      trailing: player.id == hostId
                          ? const Chip(label: Text('Anfitrião'))
                          : null,
                      selected: player.id == uid,
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: isHost
                  ? FilledButton(
                      onPressed: onlineCount >= 2 ? onStart : null,
                      child: const Text('Começar'),
                    )
                  : const Text(
                      'Aguardando o anfitrião começar a partida',
                      textAlign: TextAlign.center,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
