import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/crash_reporter.dart';
import '../data/game_repository.dart';
import '../models/room.dart';
import 'game_rules.dart';

const int _advanceAttempts = 4;
const Duration _advanceRetryGap = Duration(seconds: 2);

class GameController extends ChangeNotifier {
  GameController({
    required this.games,
    required this.reporter,
    required this.uid,
    required this.serverNow,
    int Function()? clock,
    Future<void> Function(Duration)? delay,
  }) : _clock = clock ?? (() => DateTime.now().millisecondsSinceEpoch),
       _delay = delay ?? Future<void>.delayed;

  final GameRepository games;
  final CrashReporter reporter;
  final String uid;
  final Future<int> Function() serverNow;
  final int Function() _clock;
  final Future<void> Function(Duration) _delay;

  int _offset = 0;
  Room? _room;
  String? _roundKey;
  String? _draft;
  bool _localSubmitted = false;
  bool _sending = false;
  String? _advanceKey;
  RoomStatus? _reportedStatus;
  int? _reportedRound;
  int _sendFailures = 0;
  bool _disposed = false;

  Future<void> init() async {
    try {
      _offset = await serverNow() - _clock();
    } catch (e, s) {
      unawaited(reporter.recordError(e, s));
    }
  }

  int now() => _clock() + _offset;

  int get sendFailures => _sendFailures;

  bool get submitted {
    final room = _room;
    if (room == null || room.status != RoomStatus.playing) return false;
    return _localSubmitted || _delivered(room);
  }

  Entry? get previous {
    final room = _room;
    if (room == null || room.status != RoomStatus.playing) return null;
    if (room.round == 0) return null;
    final index = room.order.indexOf(uid);
    if (index < 0) return null;
    final chain = chainFor(index, room.round, room.order.length);
    return room.entries[chain]?[room.round - 1];
  }

  void onRoom(Room room) {
    _room = room;
    _reportState(room);
    if (room.status != RoomStatus.playing) {
      _roundKey = null;
      _draft = null;
      _localSubmitted = false;
      _sending = false;
      _advanceKey = null;
      return;
    }
    final key = '${room.round}:${room.roundEndsAt}';
    if (key != _roundKey) {
      _roundKey = key;
      _draft = null;
      _localSubmitted = false;
      _sending = false;
      _advanceKey = null;
    }
    _maybeAdvance(room);
  }

  void setDraft(String content) => _draft = content;

  Future<void> submit(String content) async {
    final room = _room;
    if (room == null || room.status != RoomStatus.playing) return;
    if (!room.order.contains(uid) || submitted || _sending) return;
    final key = _roundKey;
    _sending = true;
    try {
      await games.submit(room: room, uid: uid, content: content);
      if (_roundKey == key) _localSubmitted = true;
    } catch (e, s) {
      _sendFailures++;
      unawaited(reporter.recordError(e, s));
    } finally {
      if (_roundKey == key) _sending = false;
      _notify();
    }
  }

  Future<void> onTimeUp() async {
    final room = _room;
    final key = _roundKey;
    if (room == null || key == null || room.status != RoomStatus.playing) {
      return;
    }
    if (!room.order.contains(uid)) return;
    await submit(_fallback(room));
    await _delay(const Duration(milliseconds: graceMs));
    for (var attempt = 0; attempt < _advanceAttempts; attempt++) {
      final current = _room;
      if (_disposed || _roundKey != key) return;
      if (current == null || current.status != RoomStatus.playing) return;
      if (!submitted) await submit(_fallback(current));
      try {
        await games.tryAdvance(current);
      } catch (e, s) {
        unawaited(reporter.recordError(e, s));
      }
      if (attempt < _advanceAttempts - 1) await _delay(_advanceRetryGap);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  String _fallback(Room room) {
    final draft = _draft;
    final type = typeForRound(room.round);
    if (draft == null || draft.trim().isEmpty) return emptyContentFor(type);
    return draft;
  }

  bool _delivered(Room room) {
    final index = room.order.indexOf(uid);
    if (index < 0) return false;
    final chain = chainFor(index, room.round, room.order.length);
    return room.entries[chain]?[room.round] != null;
  }

  bool _allDelivered(Room room) {
    final players = room.order.length;
    if (players == 0) return false;
    for (var i = 0; i < players; i++) {
      if (room.entries[chainFor(i, room.round, players)]?[room.round] == null) {
        return false;
      }
    }
    return true;
  }

  void _maybeAdvance(Room room) {
    final key = _roundKey;
    if (key == null || _advanceKey == key || !_allDelivered(room)) return;
    _advanceKey = key;
    unawaited(_advance(room, key));
  }

  Future<void> _advance(Room room, String key) async {
    try {
      await games.tryAdvance(room);
    } catch (e, s) {
      unawaited(reporter.recordError(e, s));
      if (_advanceKey == key) _advanceKey = null;
    }
  }

  void _reportState(Room room) {
    if (_reportedStatus != room.status) {
      _reportedStatus = room.status;
      unawaited(reporter.setKey('roomStatus', room.status.name));
    }
    if (_reportedRound != room.round) {
      _reportedRound = room.round;
      unawaited(reporter.setKey('round', room.round));
    }
  }
}
