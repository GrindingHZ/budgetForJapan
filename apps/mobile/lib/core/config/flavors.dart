import 'package:flutter/services.dart' show appFlavor;

import 'env.dart';

/// Android flavors (TR-NET-02): dev (my.bolui.app.dev) and prod (my.bolui.app).
enum Flavor {
  dev,
  prod;

  /// The flavor of this build: `--flavor`, else ENV_NAME.
  static Flavor get current {
    final name = appFlavor ?? Env.envName;
    return values.firstWhere((f) => f.name == name, orElse: () => Flavor.dev);
  }

  String get applicationId => switch (this) {
    Flavor.dev => 'my.bolui.app.dev',
    Flavor.prod => 'my.bolui.app',
  };
}
