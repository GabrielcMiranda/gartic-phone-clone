import 'dart:ui';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'core/crash_reporter.dart';
import 'data/firebase_room_backend.dart';
import 'data/game_repository.dart';
import 'data/presence.dart';
import 'data/room_repository.dart';
import 'data/session.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final crashlytics = FirebaseCrashlytics.instance;
  FlutterError.onError = crashlytics.recordFlutterFatalError;
  PlatformDispatcher.instance.onError = (error, stack) {
    crashlytics.recordError(error, stack, fatal: true);
    return true;
  };

  final backend = FirebaseRoomBackend(FirebaseDatabase.instance);
  runApp(
    CassebPhoneApp(
      reporter: FirebaseCrashReporter(crashlytics),
      session: FirebaseSession(FirebaseAuth.instance),
      rooms: RoomRepository(backend),
      presence: Presence(backend),
      games: GameRepository(backend),
      serverNow: backend.serverNow,
    ),
  );
}
