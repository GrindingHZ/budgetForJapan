import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Adds the bundled Inter font's SIL OFL to Settings → Licences.
void registerFontLicenses() => LicenseRegistry.addLicense(() async* {
  final ofl = await rootBundle.loadString('assets/fonts/OFL.txt');
  yield LicenseEntryWithLineBreaks(const ['Inter'], ofl);
});
