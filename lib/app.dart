import 'package:flutter/material.dart';

import 'core/crash_reporter.dart';
import 'data/presence.dart';
import 'data/room_repository.dart';
import 'data/session.dart';
import 'features/home/home_screen.dart';
import 'features/room/room_screen.dart';

class CassebPhoneApp extends StatefulWidget {
  const CassebPhoneApp({
    required this.reporter,
    required this.session,
    required this.rooms,
    required this.presence,
    super.key,
  });

  final CrashReporter reporter;
  final Session session;
  final RoomRepository rooms;
  final Presence presence;

  @override
  State<CassebPhoneApp> createState() => _CassebPhoneAppState();
}

class _CassebPhoneAppState extends State<CassebPhoneApp> {
  (String, String)? _entered;

  void _enter(String code, String uid) {
    widget.reporter.setKey('room', code);
    setState(() => _entered = (code, uid));
  }

  void _exit() => setState(() => _entered = null);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'casseb-phone',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),
      home: switch (_entered) {
        null => HomeScreen(
          session: widget.session,
          rooms: widget.rooms,
          reporter: widget.reporter,
          onEntered: _enter,
        ),
        (final code, final uid) => RoomScreen(
          key: ValueKey(code),
          code: code,
          uid: uid,
          rooms: widget.rooms,
          presence: widget.presence,
          playingBuilder: (_) => const _ComingSoon(),
          albumBuilder: (_) => const _ComingSoon(),
          onStart: (_) {},
          onExit: _exit,
        ),
      },
    );
  }
}

class _ComingSoon extends StatelessWidget {
  const _ComingSoon();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: Text('Em breve')));
  }
}
