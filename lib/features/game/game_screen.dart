import 'package:flutter/material.dart';

import '../../core/widgets/status_view.dart';
import '../../game/game_controller.dart';
import '../../game/game_rules.dart';
import '../../models/room.dart';
import 'draw_screen.dart';
import 'round_timer.dart';
import 'waiting_screen.dart';
import 'write_screen.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.room, required this.controller});

  final Room room;
  final GameController controller;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  int _attempt = 0;
  int _seenFailures = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.onRoom(widget.room);
    _seenFailures = widget.controller.sendFailures;
    widget.controller.addListener(_onController);
  }

  @override
  void didUpdateWidget(covariant GameScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onController);
      widget.controller.addListener(_onController);
      _seenFailures = widget.controller.sendFailures;
    }
    widget.controller.onRoom(widget.room);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onController);
    super.dispose();
  }

  void _onController() {
    if (!mounted) return;
    final failures = widget.controller.sendFailures;
    if (failures != _seenFailures) {
      _seenFailures = failures;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(
          content: Text('Não foi possível enviar. Tente de novo.'),
        ),
      );
      setState(() => _attempt++);
      return;
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final room = widget.room;
    final controller = widget.controller;
    if (!room.order.contains(controller.uid)) {
      return const Scaffold(
        body: StatusView(
          icon: Icons.hourglass_empty,
          message: 'Aguarde a próxima partida',
        ),
      );
    }
    final previous = controller.previous;
    final type = typeForRound(room.round);
    final stageKey = ValueKey('${room.round}:${room.roundEndsAt}:$_attempt');
    final Widget stage;
    if (controller.submitted) {
      stage = WaitingScreen(room: room);
    } else if (room.round > 0 && previous == null) {
      stage = const StatusView.loading();
    } else if (type == EntryType.drawing) {
      stage = DrawScreen(
        key: stageKey,
        previous: previous!,
        onChanged: controller.setDraft,
        onSubmit: controller.submit,
      );
    } else {
      stage = WriteScreen(
        key: stageKey,
        previous: previous,
        onChanged: controller.setDraft,
        onSubmit: controller.submit,
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text('Rodada ${room.round + 1} de ${room.totalRounds}'),
        automaticallyImplyLeading: false,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: RoundTimer(
              endsAt: room.roundEndsAt,
              now: controller.now,
              durationMs: durationMs(type),
              onExpired: controller.onTimeUp,
            ),
          ),
          Expanded(child: stage),
        ],
      ),
    );
  }
}
