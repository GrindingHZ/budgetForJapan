import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/features/capture/data/models/extract_dto.dart';
import 'package:bolui/features/capture/domain/entities/ai_reading.dart';
import 'package:bolui/features/payments/domain/entities/payment_type.dart';

void main() {
  test('the response by id; bad results are dropped, the first id wins', () {
    final r = ExtractDto.response({
      'model': 'claude-haiku-5-5',
      'results': [
        {
          'id': 'w1',
          'isPayment': true,
          'type': 'received',
          'amountSen': 10,
          'currency': 'MYR',
          'counterparty': 'TANING MARIO',
          'counterpartyKind': 'person',
          'categoryId': 'income',
          'confidence': 0.92,
        },
        {'id': 'w1', 'isPayment': false, 'confidence': 1},
        {'id': 'w2', 'isPayment': 'yes', 'confidence': 1},
        {
          'id': 'w3',
          'isPayment': true,
          'type': null,
          'amountSen': -5,
          'counterparty': '',
          'counterpartyKind': 'own_account',
          'categoryId': null,
          'confidence': 1.5,
        },
        'junk',
      ],
    });
    expect(r.keys, ['w1', 'w3']);
    expect(
      r['w1'],
      const AiReading(
        isPayment: true,
        type: PaymentType.received,
        amountSen: 10,
        currency: 'MYR',
        counterparty: 'TANING MARIO',
        counterpartyKind: AiCounterpartyKind.person,
        categoryId: 'income',
        confidence: 0.92,
      ),
    );
    expect(
      r['w3'],
      const AiReading(
        isPayment: true,
        counterpartyKind: AiCounterpartyKind.ownAccount,
        confidence: 1,
      ),
    );
    expect(ExtractDto.response('nope'), isEmpty);
  });
}
