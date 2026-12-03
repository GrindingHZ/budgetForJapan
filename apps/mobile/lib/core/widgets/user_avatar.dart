import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// A round avatar with the person's initials (no photos of people in v1),
/// tinted by name so a list of people is easy to scan.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.name, this.radius = 20});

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
    final c = context.colors;
    final tints = [c.fgPrimary, c.needs, c.wants, c.savings];
    final seed = name.trim().codeUnits.fold(0, (a, b) => a + b);
    final tint = tints[seed % tints.length];
    final size = radius * 2;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: tint.withValues(alpha: 0.14),
          shape: BoxShape.circle,
        ),
        child: Text(
          initials(name),
          maxLines: 1,
          textScaler: TextScaler.noScaling,
          style: AppText.label1.copyWith(
            color: tint,
            fontSize: (size * 0.36).clamp(11, 28),
            height: 1,
          ),
        ),
      ),
    );
  }
}
