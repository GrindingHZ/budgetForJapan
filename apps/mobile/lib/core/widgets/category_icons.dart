import 'package:flutter/widgets.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

/// The Phosphor icon of a category, by the canonical id of its default
/// (core/database/default_categories.dart). Custom categories without a
/// "works like" default get a tag.
abstract final class CategoryIcons {
  static IconData of(String? canonicalId) => switch (canonicalId) {
    'food' => PhosphorIconsRegular.forkKnife,
    'groceries' => PhosphorIconsRegular.shoppingCart,
    'transport' => PhosphorIconsRegular.car,
    'bills' => PhosphorIconsRegular.receipt,
    'shopping' => PhosphorIconsRegular.shoppingBag,
    'savings' => PhosphorIconsRegular.piggyBank,
    'other' => PhosphorIconsRegular.dotsThreeOutline,
    'income' => PhosphorIconsRegular.wallet,
    'refund' => PhosphorIconsRegular.arrowCounterClockwise,
    _ => PhosphorIconsRegular.tag,
  };
}
