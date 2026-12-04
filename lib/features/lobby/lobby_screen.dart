import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import '../../core/widgets/player_avatar.dart';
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
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 16,
                        horizontal: 8,
                      ),
                      child: Column(
                        children: [
                          Text(
                            'Código da sala',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: AppColors.muted,
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SelectableText(
                                room.code,
                                style: theme.textTheme.displaySmall?.copyWith(
                                  fontFamily: bodyFont,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 48,
                                  letterSpacing: 8,
                                  color: AppColors.primary,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Copiar código',
                                icon: const Icon(Icons.copy),
                                onPressed: () => Clipboard.setData(
                                  ClipboardData(text: room.code),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Jogadores (${room.players.length}/$maxPlayers)',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  for (final player in room.players)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        tileColor: player.id == hostId
                            ? AppColors.accentSoft
                            : AppColors.surface,
                        leading: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            PlayerAvatar(id: player.id, name: player.name),
                            Positioned(
                              right: -2,
                              bottom: -2,
                              child: Container(
                                width: 14,
                                height: 14,
                                decoration: BoxDecoration(
                                  color: player.online
                                      ? AppColors.online
                                      : AppColors.muted,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.surface,
                                    width: 2,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        title: Text(player.name),
                        subtitle: player.online ? null : const Text('Offline'),
                        trailing: player.id == hostId
                            ? const Chip(
                                avatar: Icon(
                                  Icons.star,
                                  size: 18,
                                  color: AppColors.onAccent,
                                ),
                                label: Text('Anfitrião'),
                              )
                            : null,
                        selected: player.id == uid,
                      ),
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
                  : Text(
                      'Aguardando o anfitrião começar a partida',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
