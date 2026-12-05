import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/features/capture/data/models/templates_dto.dart';
import 'package:bolui/features/capture/domain/entities/ai_reading.dart';
import 'package:bolui/features/capture/domain/entities/capture_template.dart';
import 'package:bolui/features/payments/domain/entities/payment_type.dart';

/// ADR 0025: GET /v1/capture/templates and POST /v1/capture/feedback bodies.
void main() {
  test('trusted templates, rejected ids, channels and the cursor', () {
    final u = TemplatesDto.response({
      'serverTime': '2026-12-05T04:00:00.000Z',
      'templates': [
        {
          'id': 't1',
          'app': 'my.com.tngdigital.ewallet',
          'title': 'payment',
          'body': 'you have paid {AMT} for {CP}.',
          'status': 'trusted',
          'isPayment': true,
          'type': 'spent',
          'counterpartyKind': 'business',
          'categoryId': 'food',
          'amountIndex': 0,
          'updatedAt': '2026-12-05T03:00:00.000Z',
        },
        {
          'id': 't2',
          'app': 'my.com.tngdigital.ewallet',
          'title': 'weekend treat!',
          'body': 'get up to {AMT} cashback with gopaylater. t&c apply.',
          'status': 'trusted',
          'isPayment': false,
          'type': null,
          'counterpartyKind': 'unknown',
          'categoryId': null,
          'amountIndex': null,
          'updatedAt': '2026-12-05T03:00:00.000Z',
        },
        {'id': 't3', 'status': 'rejected'},
        {'id': 't4', 'status': 'trusted', 'app': 'a'},
        {'id': 't5', 'status': 'candidate'},
        'junk',
      ],
      'promoChannels': [
        {'app': 'my.com.tngdigital.ewallet', 'channel': 'promo'},
        {'app': 'x'},
      ],
    });
    expect(u.serverTime, '2026-12-05T04:00:00.000Z');
    expect(u.trusted.map((t) => t.id), ['t1', 't2']);
    expect(
      u.trusted.first,
      CaptureTemplate(
        id: 't1',
        app: 'my.com.tngdigital.ewallet',
        title: 'payment',
        body: 'you have paid {AMT} for {CP}.',
        isPayment: true,
        type: PaymentType.spent,
        counterpartyKind: AiCounterpartyKind.business,
        categoryId: 'food',
        amountIndex: 0,
        updatedAt: DateTime.utc(2026, 12, 5, 3).millisecondsSinceEpoch,
      ),
    );
    expect(u.trusted.last.type, isNull);
    expect(u.rejected, {'t3'});
    expect(u.promoChannels, {
      (app: 'my.com.tngdigital.ewallet', channel: 'promo'),
    });
  });

  test('a body that is not an object throws', () {
    expect(() => TemplatesDto.response('nope'), throwsFormatException);
  });

  test('feedback body', () {
    expect(
      TemplatesDto.feedback(const [
        TemplateVote(templateId: 't1', isPayment: true),
        TemplateVote(templateId: 't2', isPayment: false),
      ]),
      {
        'items': [
          {'templateId': 't1', 'isPayment': true},
          {'templateId': 't2', 'isPayment': false},
        ],
      },
    );
  });
}
