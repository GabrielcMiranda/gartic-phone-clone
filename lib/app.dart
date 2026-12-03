import 'package:flutter/material.dart';

import 'core/crash_reporter.dart';
import 'data/room_repository.dart';
import 'data/session.dart';
import 'features/home/home_screen.dart';

class CassebPhoneApp extends StatelessWidget {
  const CassebPhoneApp({
    required this.reporter,
    required this.session,
    required this.rooms,
    super.key,
  });

  final CrashReporter reporter;
  final Session session;
  final RoomRepository rooms;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'casseb-phone',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),
      home: HomeScreen(
        session: session,
        rooms: rooms,
        reporter: reporter,
        onEntered: (code, uid) {},
      ),
    );
  }
}
