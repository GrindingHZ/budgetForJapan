import 'package:flutter/material.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/placeholder_screen.dart';

/// Social (ui-direction.md): Feed / Friends / Groups as top tabs. Placeholders
/// until the social agents fill each tab.
class SocialScreen extends StatelessWidget {
  const SocialScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.navSocial),
          bottom: TabBar(
            tabs: [
              Tab(text: l.socialFeed),
              Tab(text: l.socialFriends),
              Tab(text: l.socialGroups),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            PlaceholderBody(title: l.socialFeed),
            PlaceholderBody(title: l.socialFriends),
            PlaceholderBody(title: l.socialGroups),
          ],
        ),
      ),
    );
  }
}
