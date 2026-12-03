import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../features/categories/domain/entities/category.dart';
import '../l10n/l10n.dart';
import '../theme/tokens.dart';

/// The words, colours and icons of the three buckets (glossary 1.5,
/// ui-direction.md).
extension BucketLabels on Bucket {
  String label(AppLocalizations l) => switch (this) {
    Bucket.needs => l.bucketNeeds,
    Bucket.wants => l.bucketWants,
    Bucket.savings => l.bucketSavings,
  };

  Color color(BoLuiColors c) => switch (this) {
    Bucket.needs => c.needs,
    Bucket.wants => c.wants,
    Bucket.savings => c.savings,
  };

  IconData get icon => switch (this) {
    Bucket.needs => PhosphorIconsRegular.house,
    Bucket.wants => PhosphorIconsRegular.shoppingBag,
    Bucket.savings => PhosphorIconsRegular.piggyBank,
  };
}
