import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import '../database/open_database.dart';
import 'providers.dart';
import 'session.dart';

/// The providers of a workmanager isolate (lib/background_main.dart): its own
/// database connection, and no UI, so a second 401 just ends the run.
Future<ProviderContainer> backgroundContainer({
  List<Override> overrides = const [],
}) async => ProviderContainer(
  overrides: [
    databaseProvider.overrideWithValue(await openAppDatabase()),
    apiCredentialsProvider.overrideWith(
      (ref) => GatewayCredentials(
        ref.watch(authGatewayProvider),
        onUnauthorized: () async {},
      ),
    ),
    ...overrides,
  ],
);
