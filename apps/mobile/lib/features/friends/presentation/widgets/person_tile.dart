import 'package:flutter/material.dart';

import '../../../../core/widgets/ui/ui.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../domain/entities/user_summary.dart';

/// A person: display name and @username (BR-PRV-04: nothing else).
class PersonTile extends StatelessWidget {
  const PersonTile({
    super.key,
    required this.user,
    this.trailing,
    this.subtitle,
    this.onTap,
  });

  final UserSummary user;
  final Widget? trailing;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ListCell(
    media: UserAvatar(name: user.name, photoUrl: user.avatarUrl),
    title: user.name,
    description: subtitle ?? '@${user.username}',
    end: trailing,
    onTap: onTap,
  );
}
