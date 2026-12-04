import 'package:flutter/material.dart';

import '../theme.dart';

String initialsOf(String name) {
  final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  final letters = [
    for (final word in words.take(2))
      String.fromCharCode(word.runes.first).toUpperCase(),
  ];
  return letters.isEmpty ? '?' : letters.join();
}

class PlayerAvatar extends StatelessWidget {
  const PlayerAvatar({
    super.key,
    required this.id,
    required this.name,
    this.radius = 20,
  });

  final String id;
  final String name;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.avatarFor(id),
      child: Text(
        initialsOf(name),
        style: Theme.of(context).textTheme.labelLarge
            ?.copyWith(color: AppColors.onAvatar, fontSize: radius * 0.8),
      ),
    );
  }
}
