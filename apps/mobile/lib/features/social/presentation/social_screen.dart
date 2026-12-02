import 'package:flutter/material.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/placeholder_screen.dart';

/// Social (ui-direction.md): Feed / Friends / Groups as top tabs. The router
/// passes each tab's screen (features/feed, friends, groups), so this
/// feature imports none of them (TR-ARC-04).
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
    return Scaffold(
      appBar: AppBar(
        title: Text(l.navSocial),
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            Tab(text: l.socialFeed),
            Tab(text: l.socialFriends),
            Tab(text: l.socialGroups),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          widget.feed ?? PlaceholderBody(title: l.socialFeed),
          widget.friends ?? PlaceholderBody(title: l.socialFriends),
          widget.groups ?? PlaceholderBody(title: l.socialGroups),
        ],
      ),
    );
  }
}
