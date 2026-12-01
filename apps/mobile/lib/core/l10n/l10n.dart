import 'package:flutter/widgets.dart';

import 'gen/app_localizations.dart';

export 'gen/app_localizations.dart';

extension L10nContext on BuildContext {
  /// All user strings come from the ARB files (spec 0.1 Language).
  AppLocalizations get l10n => AppLocalizations.of(this);
}
