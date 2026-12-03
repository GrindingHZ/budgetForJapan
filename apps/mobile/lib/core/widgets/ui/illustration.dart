import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Spot and hero illustrations from CDS (Apache-2.0, docs/design/NOTICE.md),
/// recoloured to BoLui green, with a light and a dark version each.
enum BoLuiIllustration {
  // Hero: empty, error, success and onboarding states (square).
  spending,
  history,
  allCaughtUp,
  success,
  readNotifications,
  pushOptIn,
  openEmail,
  verifyEmail,
  privacy,
  secure,
  getStarted,
  friends,
  groups,
  monthly,
  noIncome,
  error,
  offline,
  support,
  update,
  photo,
  // Spot: promo cards and list media (square).
  bell,
  checklist,
  piggyBank,
  pieChart,
  insight,
  invite,
  trophy,
  summaryReady,
  share,
  phoneAlert,
  shield,
  clock,
  // Spot rectangles (2:1).
  scanCode,
  inviteWide;

  bool get isWide => this == scanCode || this == inviteWide;
}

/// Draws a [BoLuiIllustration] in the version for the current brightness.
/// Decorative: hidden from screen readers, as the text beside it says it all.
class Illustration extends StatelessWidget {
  const Illustration(this.illustration, {super.key, this.size = 160});

  final BoLuiIllustration illustration;

  /// Height; wide illustrations are twice as wide.
  final double size;

  @override
  Widget build(BuildContext context) {
    final mode = Theme.of(context).brightness == Brightness.dark
        ? 'dark'
        : 'light';
    final width = illustration.isWide ? size * 2 : size;
    return ExcludeSemantics(
      child: SvgPicture.asset(
        'assets/illustrations/$mode/${illustration.name}.svg',
        width: width,
        height: size,
        placeholderBuilder: (_) => SizedBox(width: width, height: size),
      ),
    );
  }
}
