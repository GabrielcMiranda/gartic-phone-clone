import 'dart:async';

import 'package:flutter/material.dart';

class RoundTimer extends StatefulWidget {
  const RoundTimer({
    super.key,
    required this.endsAt,
    required this.now,
    required this.onExpired,
  });

  final int endsAt;
  final int Function() now;
  final VoidCallback onExpired;

  @override
  State<RoundTimer> createState() => _RoundTimerState();
}

class _RoundTimerState extends State<RoundTimer> {
  Timer? _ticker;
  int _firedFor = -1;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) => _tick());
  }

  @override
  void didUpdateWidget(covariant RoundTimer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.endsAt != widget.endsAt) _firedFor = -1;
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _tick() {
    if (!mounted) return;
    if (_remainingMs() <= 0 && _firedFor != widget.endsAt) {
      _firedFor = widget.endsAt;
      widget.onExpired();
    }
    setState(() {});
  }

  int _remainingMs() {
    final left = widget.endsAt - widget.now();
    return left < 0 ? 0 : left;
  }

  @override
  Widget build(BuildContext context) {
    final seconds = (_remainingMs() / 1000).ceil();
    final theme = Theme.of(context);
    return Text(
      '$seconds',
      textAlign: TextAlign.center,
      style: theme.textTheme.displaySmall?.copyWith(
        color: seconds <= 10 ? theme.colorScheme.error : null,
      ),
    );
  }
}
