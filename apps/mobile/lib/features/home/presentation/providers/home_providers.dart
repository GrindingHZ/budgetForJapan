import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/constants.dart';
import '../../../../core/di/repositories.dart';
import '../../../payments/domain/entities/payment.dart';

/// Home: the latest saved payments (spec 10.1).
final latestPaymentsProvider = StreamProvider<List<Payment>>(
  (ref) => ref
      .watch(paymentRepositoryProvider)
      .watchLatest(AppConstants.homeLatestCount),
);
