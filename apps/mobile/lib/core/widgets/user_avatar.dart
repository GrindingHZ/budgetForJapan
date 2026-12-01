import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// A round avatar with the person's initials (no photos of people in v1).
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.name, this.radius = 18});

  final String name;
  final double radius;

  static String initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    final first = parts.first.characters.first;
    final second = parts.length > 1 ? parts[1].characters.first : '';
    return (first + second).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final c = BoLuiColors.of(context);
    return CircleAvatar(
      radius: radius,
      backgroundColor: c.primary.withValues(alpha: 0.14),
      child: Text(
        initials(name),
        style: BoLuiType.label.copyWith(color: c.primary),
      ),
    );
  }
}
