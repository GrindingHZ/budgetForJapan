import 'package:flutter/material.dart';

import '../media/avatar_peek.dart';
import '../theme/tokens.dart';

/// A round avatar: the person's profile photo when they have one, else their
/// initials tinted by name so a list of people is easy to scan. The initials
/// also show while the photo loads and when it cannot be loaded (the link
/// lasts 60 minutes).
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.name,
    this.radius = 20,
    this.photoUrl,
  });

  final String name;
  final double radius;

  /// The profile photo link, or null for initials.
  final String? photoUrl;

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
      child: AvatarPhoto(
        url: photoUrl,
        size: size,
        fallback: Container(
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
      ),
    );
  }
}

/// A [size] circle with the photo at [url] over [fallback]. The fallback
/// shows until the first frame arrives and stays when loading fails, so the
/// circle is never empty or broken. Holding a photo shows it big.
class AvatarPhoto extends StatelessWidget {
  const AvatarPhoto({
    super.key,
    required this.url,
    required this.size,
    required this.fallback,
  });

  final String? url;
  final double size;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    final u = url;
    if (u == null || u.isEmpty) return fallback;
    // Decode at the size shown, not the stored 512 px.
    final px = (size * MediaQuery.devicePixelRatioOf(context)).round();
    return AvatarPeek(url: u, child: _circle(u, px));
  }

  Widget _circle(String u, int px) {
    return SizedBox.square(
      dimension: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          fallback,
          ClipOval(
            child: Image.network(
              u,
              fit: BoxFit.cover,
              cacheWidth: px,
              gaplessPlayback: true,
              frameBuilder: (context, child, frame, synchronous) {
                if (synchronous) return child;
                return AnimatedOpacity(
                  opacity: frame == null ? 0 : 1,
                  duration: AppMotion.moderate1,
                  curve: AppMotion.global,
                  child: child,
                );
              },
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }
}
