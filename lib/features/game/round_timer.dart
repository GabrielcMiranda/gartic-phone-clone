import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme.dart';

class RoundTimer extends StatefulWidget {
  const RoundTimer({
    super.key,
    required this.endsAt,
    required this.now,
    required this.onExpired,
    this.durationMs,
  });

  final int endsAt;
  final int Function() now;
  final VoidCallback onExpired;
  final int? durationMs;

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
    final remaining = _remainingMs();
    final seconds = (remaining / 1000).ceil();
    final theme = Theme.of(context);
    final alert = seconds <= 10;
    final color = alert ? AppColors.alert : AppColors.primary;
    final total = widget.durationMs;
    final label = Text(
      '$seconds',
      textAlign: TextAlign.center,
      style: theme.textTheme.displaySmall?.copyWith(
        color: alert ? AppColors.alert : null,
      ),
    );
    if (total == null || total <= 0) return label;
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: (remaining / total).clamp(0.0, 1.0),
              minHeight: 12,
              color: color,
              backgroundColor: AppColors.outline,
            ),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(width: 56, child: label),
      ],
    );
  }
}
