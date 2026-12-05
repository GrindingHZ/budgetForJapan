import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/repositories.dart';
import '../../domain/entities/payment.dart';

/// One saved payment, live. Null when it is missing or deleted.
final paymentByIdProvider = StreamProvider.autoDispose.family<Payment?, String>(
  (ref, id) => ref.watch(paymentRepositoryProvider).watchById(id),
);
