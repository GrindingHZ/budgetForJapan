import 'package:flutter/services.dart' show appFlavor;

import 'env.dart';

/// Android flavors (TR-NET-02): dev (my.saku.app.dev), staging
/// (my.saku.app.staging) and prod (my.saku.app).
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
    Flavor.dev => 'my.saku.app.dev',
    Flavor.staging => 'my.saku.app.staging',
    Flavor.prod => 'my.saku.app',
  };
}
