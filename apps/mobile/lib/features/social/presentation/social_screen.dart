import 'package:flutter/material.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/placeholder_screen.dart';
import '../../../core/widgets/ui/ui.dart';

/// Social (ui-direction.md): Feed / Friends / Groups as segmented tabs under
/// a large title. The router passes each tab's screen (features/feed,
/// friends, groups), so this feature imports none of them (TR-ARC-04).
class SocialScreen extends StatefulWidget {
  const SocialScreen({
    super.key,
    this.tab,
    this.feed,
    this.friends,
    this.groups,
  });

  /// The tab to open: feed | friends | requests (Friends) | groups
  /// (`/social?tab=…`, from `/friends` links and notification taps).
  final String? tab;
  final Widget? feed;
  final Widget? friends;
  final Widget? groups;

  static int? indexOf(String? tab) => switch (tab) {
    'feed' => 0,
    'friends' || 'requests' => 1,
    'groups' => 2,
    _ => null,
  };

  @override
  State<SocialScreen> createState() => _SocialScreenState();
}

class _SocialScreenState extends State<SocialScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(
    length: 3,
    vsync: this,
    initialIndex: SocialScreen.indexOf(widget.tab) ?? 0,
  );

  @override
  void didUpdateWidget(SocialScreen old) {
    super.didUpdateWidget(old);
    final i = SocialScreen.indexOf(widget.tab);
    if (widget.tab != old.tab && i != null) _tabs.animateTo(i);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.gutter,
                AppSpace.s16,
                AppSpace.gutter,
                AppSpace.s12,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  l.navSocial,
                  style: AppText.title1.copyWith(color: c.fg),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.gutter - AppSpace.s4,
                0,
                AppSpace.gutter,
                AppSpace.s8,
              ),
              // Follows swipes between pages as well as taps.
              child: AnimatedBuilder(
                animation: _tabs,
                builder: (context, _) => SegmentedTabs<int>(
                  key: const Key('social-tabs'),
                  segments: {
                    0: l.socialFeed,
                    1: l.socialFriends,
                    2: l.socialGroups,
                  },
                  selected: _tabs.index,
                  onChanged: _tabs.animateTo,
                ),
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabs,
                children: [
                  widget.feed ?? PlaceholderBody(title: l.socialFeed),
                  widget.friends ?? PlaceholderBody(title: l.socialFriends),
                  widget.groups ?? PlaceholderBody(title: l.socialGroups),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
