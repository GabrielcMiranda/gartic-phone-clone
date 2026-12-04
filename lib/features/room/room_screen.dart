import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/widgets/status_view.dart';
import '../../data/presence.dart';
import '../../data/room_repository.dart';
import '../../models/room.dart';
import '../lobby/lobby_screen.dart';

class RoomScreen extends StatefulWidget {
  const RoomScreen({
    required this.code,
    required this.uid,
    required this.rooms,
    required this.presence,
    required this.playingBuilder,
    required this.albumBuilder,
    required this.onStart,
    required this.onExit,
    super.key,
  });

  final String code;
  final String uid;
  final RoomRepository rooms;
  final Presence presence;
  final Widget Function(Room room) playingBuilder;
  final Widget Function(Room room) albumBuilder;
  final void Function(Room room) onStart;
  final VoidCallback onExit;

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  late final Stream<Room?> _room = widget.rooms.watchRoom(widget.code);
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    widget.presence.start(widget.code, widget.uid);
  }

  @override
  void dispose() {
    unawaited(widget.presence.stop());
    super.dispose();
  }

  Future<void> _confirmLeave() async {
    if (_leaving) return;
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sair da sala?'),
        content: const Text('Você deixará a partida.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sair'),
          ),
        ],
      ),
    );
    if (leave != true || !mounted) return;
    setState(() => _leaving = true);
    try {
      await widget.presence.stop();
      await widget.rooms
          .leaveRoom(code: widget.code, uid: widget.uid)
          .timeout(const Duration(seconds: 10));
    } catch (_) {}
    widget.onExit();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: _leaving
          ? const Scaffold(body: StatusView.loading(message: 'Saindo...'))
          : StreamBuilder<Room?>(
              stream: _room,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _Closed(
                    message: 'Não foi possível abrir a sala',
                    onExit: widget.onExit,
                  );
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Scaffold(body: StatusView.loading());
                }
                final room = snapshot.data;
                if (room == null) {
                  return _Closed(
                    message: 'Esta sala foi encerrada',
                    onExit: widget.onExit,
                  );
                }
                return AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: KeyedSubtree(
                    key: ValueKey(room.status),
                    child: switch (room.status) {
                      RoomStatus.lobby => LobbyScreen(
                        room: room,
                        uid: widget.uid,
                        onStart: () => widget.onStart(room),
                        onLeave: _confirmLeave,
                      ),
                      RoomStatus.playing => widget.playingBuilder(room),
                      RoomStatus.album => widget.albumBuilder(room),
                    },
                  ),
                );
              },
            ),
    );
  }
}

class _Closed extends StatelessWidget {
  const _Closed({required this.message, required this.onExit});

  final String message;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StatusView(
        icon: Icons.door_front_door_outlined,
        message: message,
        action: FilledButton(
          onPressed: onExit,
          child: const Text('Voltar ao início'),
        ),
      ),
    );
  }
}
