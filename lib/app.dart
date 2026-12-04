import 'dart:async';

import 'package:flutter/material.dart';

import 'core/crash_reporter.dart';
import 'core/theme.dart';
import 'data/game_repository.dart';
import 'data/presence.dart';
import 'data/room_repository.dart';
import 'data/session.dart';
import 'features/album/album_screen.dart';
import 'features/game/game_screen.dart';
import 'features/home/home_screen.dart';
import 'features/room/room_screen.dart';
import 'game/game_controller.dart';
import 'models/room.dart';

class CassebPhoneApp extends StatefulWidget {
  const CassebPhoneApp({
    required this.reporter,
    required this.session,
    required this.rooms,
    required this.presence,
    required this.games,
    required this.serverNow,
    super.key,
  });

  final CrashReporter reporter;
  final Session session;
  final RoomRepository rooms;
  final Presence presence;
  final GameRepository games;
  final Future<int> Function() serverNow;

  @override
  State<CassebPhoneApp> createState() => _CassebPhoneAppState();
}

class _CassebPhoneAppState extends State<CassebPhoneApp> {
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  (String, String)? _entered;
  GameController? _controller;
  StreamSubscription<Room?>? _roomSub;

  void _enter(String code, String uid) {
    widget.reporter.setKey('room', code);
    _roomSub?.cancel();
    _controller?.dispose();
    final controller = GameController(
      games: widget.games,
      reporter: widget.reporter,
      uid: uid,
      serverNow: widget.serverNow,
    );
    unawaited(controller.init());
    _roomSub = widget.rooms.watchRoom(code).listen((room) {
      if (room != null) controller.onRoom(room);
    }, onError: (_) {});
    setState(() {
      _controller = controller;
      _entered = (code, uid);
    });
  }

  void _exit() {
    _roomSub?.cancel();
    _roomSub = null;
    _controller?.dispose();
    setState(() {
      _controller = null;
      _entered = null;
    });
  }

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } catch (e, s) {
      unawaited(widget.reporter.recordError(e, s));
      _messenger.currentState?.showSnackBar(
        const SnackBar(
          content: Text('Não foi possível continuar. Tente de novo.'),
        ),
      );
    }
  }

  @override
  void dispose() {
    _roomSub?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  Widget _home() {
    final entered = _entered;
    final controller = _controller;
    if (entered == null || controller == null) {
      return HomeScreen(
        session: widget.session,
        rooms: widget.rooms,
        reporter: widget.reporter,
        onEntered: _enter,
      );
    }
    final (code, uid) = entered;
    return RoomScreen(
      key: ValueKey(code),
      code: code,
      uid: uid,
      rooms: widget.rooms,
      presence: widget.presence,
      playingBuilder: (room) => GameScreen(room: room, controller: controller),
      albumBuilder: (room) => Builder(
        builder: (context) => AlbumScreen(
          room: room,
          uid: uid,
          onNext: () => _guard(() => widget.games.nextChain(room)),
          onPlayAgain: () => _guard(() => widget.games.playAgain(room)),
          onLeave: () => Navigator.of(context).maybePop(),
        ),
      ),
      onStart: (Room room) =>
          unawaited(_guard(() => widget.games.start(room.code))),
      onExit: _exit,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'casseb-phone',
      scaffoldMessengerKey: _messenger,
      theme: buildAppTheme(),
      home: _home(),
    );
  }
}
