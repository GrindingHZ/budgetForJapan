import 'package:flutter/material.dart';

import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../domain/entities/user_summary.dart';

/// A person: display name and @username (BR-PRV-04: nothing else).
class PersonTile extends StatelessWidget {
  const PersonTile({
    super.key,
    required this.user,
    this.trailing,
    this.subtitle,
  });

  final UserSummary user;
  final Widget? trailing;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final c = BoLuiColors.of(context);
    return ListTile(
      leading: UserAvatar(name: user.name),
      title: Text(user.name, style: BoLuiType.body),
      subtitle: Text(
        subtitle ?? '@${user.username}',
        style: BoLuiType.caption.copyWith(color: c.muted),
      ),
      trailing: trailing,
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = BoLuiColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        BoLuiSpace.m,
        BoLuiSpace.m,
        BoLuiSpace.m,
        BoLuiSpace.xs,
      ),
      child: Text(text, style: BoLuiType.label.copyWith(color: c.muted)),
    );
  }
}
