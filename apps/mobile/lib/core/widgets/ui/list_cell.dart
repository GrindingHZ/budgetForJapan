import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../theme/tokens.dart';

/// A list row: media (40-px circle), title and description, an end value
/// with optional detail line, then a chevron or a custom [end] widget.
class ListCell extends StatelessWidget {
  const ListCell({
    super.key,
    required this.title,
    this.description,
    this.media,
    this.value,
    this.valueDetail,
    this.valueColor,
    this.valueDetailColor,
    this.end,
    this.onTap,
    this.chevron = false,
    this.destructive = false,
    this.enabled = true,
  });

  /// A row that opens something: chevron at the end.
  const ListCell.navigation({
    super.key,
    required this.title,
    this.description,
    this.media,
    this.value,
    this.valueDetail,
    this.valueColor,
    this.valueDetailColor,
    required this.onTap,
    this.enabled = true,
  }) : chevron = true,
       destructive = false,
       end = null;

  /// A red action row ("Delete account").
  const ListCell.destructive({
    super.key,
    required this.title,
    this.description,
    this.media,
    required this.onTap,
    this.enabled = true,
  }) : chevron = false,
       destructive = true,
       end = null,
       value = null,
       valueDetail = null,
       valueColor = null,
       valueDetailColor = null;

  /// A row with a switch; tapping anywhere toggles it.
  factory ListCell.toggle({
    Key? key,
    required String title,
    String? description,
    Widget? media,
    required bool value,
    required ValueChanged<bool>? onChanged,
  }) => ListCell(
    key: key,
    title: title,
    description: description,
    media: media,
    enabled: onChanged != null,
    onTap: onChanged == null ? null : () => onChanged(!value),
    end: Switch(value: value, onChanged: onChanged),
  );

  final String title;
  final String? description;

  /// Usually an [IconCircle] or avatar.
  final Widget? media;

  /// End text, e.g. an amount (tabular figures).
  final String? value;

  /// Second end line under [value], e.g. "+2.4%".
  final String? valueDetail;
  final Color? valueColor;
  final Color? valueDetailColor;

  /// Custom end widget, after [value].
  final Widget? end;
  final VoidCallback? onTap;
  final bool chevron;
  final bool destructive;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final titleColor = destructive ? c.fgNegative : c.fg;
    final row = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.gutter,
        vertical: AppSpace.s12,
      ),
      child: Row(
        children: [
          if (media != null) ...[
            IconTheme.merge(
              data: IconThemeData(color: destructive ? c.fgNegative : null),
              child: media!,
            ),
            const SizedBox(width: AppSpace.s12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: AppText.headline.copyWith(color: titleColor),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (description != null)
                  Text(
                    description!,
                    style: AppText.label2.copyWith(color: c.fgMuted),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          if (value != null || valueDetail != null) ...[
            const SizedBox(width: AppSpace.s12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (value != null)
                  Text(
                    value!,
                    style: AppText.money(
                      AppText.headline,
                    ).copyWith(color: valueColor ?? c.fg),
                  ),
                if (valueDetail != null)
                  Text(
                    valueDetail!,
                    style: AppText.money(
                      AppText.label2,
                    ).copyWith(color: valueDetailColor ?? c.fgMuted),
                  ),
              ],
            ),
          ],
          if (end != null) ...[const SizedBox(width: AppSpace.s12), end!],
          if (chevron) ...[
            const SizedBox(width: AppSpace.s8),
            Icon(
              PhosphorIconsRegular.caretRight,
              size: AppSize.iconS + 4,
              color: c.fgMuted,
            ),
          ],
        ],
      ),
    );
    final body = Opacity(opacity: enabled ? 1 : 0.5, child: row);
    if (onTap == null) return body;
    return InkWell(onTap: enabled ? onTap : null, child: body);
  }
}
