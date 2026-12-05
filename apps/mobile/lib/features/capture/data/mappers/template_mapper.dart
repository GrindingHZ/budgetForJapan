import '../../../../core/database/app_database.dart';
import '../../../payments/domain/entities/payment_type.dart';
import '../../domain/entities/ai_reading.dart';
import '../../domain/entities/capture_template.dart';

/// Drift row → domain (TR-ARC-02).
CaptureTemplate templateFromRow(CaptureTemplateRow r) => CaptureTemplate(
  id: r.id,
  app: r.app,
  title: r.title,
  body: r.body,
  isPayment: r.isPayment,
  type: r.type == 'spent' || r.type == 'received'
      ? PaymentType.fromWire(r.type!)
      : null,
  counterpartyKind: AiCounterpartyKind.fromWire(r.counterpartyKind),
  categoryId: r.categoryId,
  amountIndex: r.amountIndex,
  updatedAt: r.updatedAt,
);

CaptureTemplateRow templateToRow(CaptureTemplate t) => CaptureTemplateRow(
  id: t.id,
  app: t.app,
  title: t.title,
  body: t.body,
  isPayment: t.isPayment,
  type: t.type?.wireName,
  counterpartyKind: t.counterpartyKind.wireName,
  categoryId: t.categoryId,
  amountIndex: t.amountIndex,
  updatedAt: t.updatedAt,
);
