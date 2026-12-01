import 'package:flutter/services.dart' show appFlavor;

import 'env.dart';

/// Android flavors (TR-NET-02): dev (my.bolui.app.dev), staging
/// (my.bolui.app.staging) and prod (my.bolui.app).
enum Flavor {
  dev,
  staging,
  prod;

  /// The flavor of this build: `--flavor`, else ENV_NAME.
  static Flavor get current {
    final name = appFlavor ?? Env.envName;
    return values.firstWhere((f) => f.name == name, orElse: () => Flavor.dev);
  }

  String get applicationId => switch (this) {
    Flavor.dev => 'my.bolui.app.dev',
    Flavor.staging => 'my.bolui.app.staging',
    Flavor.prod => 'my.bolui.app',
  };
}
