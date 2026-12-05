import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/features/capture/data/models/extract_dto.dart';
import 'package:bolui/features/capture/domain/entities/ai_reading.dart';
import 'package:bolui/features/capture/domain/repositories/ai_reading_repositories.dart';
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

  test('ADR 0025 the channel is sent when known; the template id is read', () {
    final body = ExtractDto.request([
      const ExtractItem(id: 'w1', app: 'a', text: 't', channel: 'pay'),
      const ExtractItem(id: 'w2', app: 'a', text: 't'),
    ]);
    final items = (body['items']! as List).cast<Map<String, Object?>>();
    expect(items[0]['channel'], 'pay');
    expect(items[1].containsKey('channel'), isFalse);
    final r = ExtractDto.response({
      'model': 'm',
      'results': [
        {
          'id': 'w1',
          'isPayment': false,
          'confidence': 0.9,
          'source': 'template',
          'templateId': 'tpl-1',
        },
        {
          'id': 'w2',
          'isPayment': false,
          'confidence': 0.9,
          'source': 'ai',
          'templateId': null,
        },
      ],
    });
    expect(r['w1']?.templateId, 'tpl-1');
    expect(r['w2']?.templateId, isNull);
  });
}
