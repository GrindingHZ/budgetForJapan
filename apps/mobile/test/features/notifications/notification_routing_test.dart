import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/features/notifications/domain/entities/app_notification.dart';
import 'package:bolui/features/notifications/domain/rules/notification_routing.dart';

/// TC-PSH-01: a tapped notification opens the route of its target.
void main() {
  String? route(String type, String? targetType, [String? id]) =>
      notificationLocation(
        AppNotification(
          id: 'n1',
          type: type,
          title: 't',
          body: 'b',
          createdAt: DateTime.utc(2026, 11, 30),
          target: targetType == null
              ? null
              : NotificationTarget(targetType, id),
        ),
      );

  test('post opens the post', () {
    expect(route('new_post', 'post', 'p1'), '/posts/p1');
    expect(route('reaction', 'post', 'p 2'), '/posts/p%202');
  });

  test('group opens the group', () {
    expect(route('join_request', 'group', 'g1'), '/groups/g1');
    expect(route('join_approved', 'group', 'g1'), '/groups/g1');
  });

  test('friends opens requests, or friends for an accepted request', () {
    expect(route('friend_request_received', 'friends'), '/social?tab=requests');
    expect(
      route('friend_request_accepted', 'friends', 'u1'),
      '/social?tab=friends',
    );
  });

  test('insight opens that month; a bad month the list', () {
    expect(
      route('insight_ready', 'insight', '2026-10'),
      '/me/insights/2026-10',
    );
    expect(route('insight_ready', 'insight', 'oct'), '/me/insights');
    expect(route('insight_ready', 'insight'), '/me/insights');
  });

  test('no target, an unknown target or a missing id opens nothing', () {
    expect(route('new_post', null), isNull);
    expect(route('promo', 'shop', 'x'), isNull);
    expect(route('new_post', 'post'), isNull);
    expect(route('join_request', 'group', '  '), isNull);
  });
}
