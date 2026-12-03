import 'package:bolui/core/l10n/l10n.dart';
import 'package:bolui/features/notifications/data/services/notification_texts.dart';
import 'package:bolui/features/notifications/domain/entities/app_notification.dart';
import 'package:bolui/features/notifications/domain/rules/notification_routing.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final l = lookupAppLocalizations(const Locale('en'));

  AppNotification n(String type, {String title = 'BoLui', String body = ''}) =>
      AppNotification(
        id: 'n1',
        type: type,
        title: title,
        body: body,
        createdAt: DateTime.utc(2026, 11, 30),
      );

  test('each type has its own title; the server line is the body', () {
    final titles = {
      for (final t in [
        NotificationTypes.friendRequestReceived,
        NotificationTypes.friendRequestAccepted,
        NotificationTypes.joinRequest,
        NotificationTypes.joinApproved,
        NotificationTypes.newPost,
        NotificationTypes.reaction,
        NotificationTypes.insightReady,
      ])
        notificationTexts(n(t, body: 'x'), l).title,
    };
    expect(titles, hasLength(7));
    expect(titles, isNot(contains('BoLui')));

    final post = notificationTexts(
      n(
        NotificationTypes.newPost,
        body: 'Mei Ling shared a payment: RM 12.50 at ZUS',
      ),
      l,
    );
    expect(post.title, 'New post');
    expect(post.body, 'Mei Ling shared a payment: RM 12.50 at ZUS');
    expect(
      notificationTexts(
        n(NotificationTypes.reaction, body: 'Ali reacted'),
        l,
      ).title,
      'New reaction',
    );
  });

  test('an empty body falls back to a line for the type', () {
    expect(
      notificationTexts(n(NotificationTypes.friendRequestReceived), l).body,
      'Someone wants to be friends',
    );
    expect(
      notificationTexts(n(NotificationTypes.insightReady, body: '  '), l).body,
      'Your summary of last month is ready',
    );
  });

  test('an unknown type keeps the server title, or the app name', () {
    expect(
      notificationTexts(n('later_type', title: 'Hello', body: 'b'), l).title,
      'Hello',
    );
    expect(notificationTexts(n('later_type', title: ''), l).title, 'BoLui');
  });

  test('the Android id is stable and non-negative', () {
    const id = '0190a1b2-c3d4-7e5f-8a9b-0c1d2e3f4a5b';
    expect(notificationId(id), notificationId(id));
    expect(notificationId(id), isNot(notificationId('${id}x')));
    expect(notificationId(id), inInclusiveRange(0, 0x7fffffff));
  });
}
