import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/features/notifications/domain/rules/push_routing.dart';

/// TR-PSH-10: a tapped push opens the deep link of its {type, id} (spec 7.5).
void main() {
  PushAction route(String? type, [String? id]) => pushActionFor(type, id);

  test('TC-PSH-01 friend request received opens Friends → requests', () {
    expect(
      route('friend_request_received', 'r1'),
      const OpenLocation('/social?tab=requests'),
    );
    expect(route('friend_request'), const OpenLocation('/social?tab=requests'));
  });

  test('TC-PSH-01 friend request accepted opens Friends', () {
    expect(
      route('friend_request_accepted', 'u1'),
      const OpenLocation('/social?tab=friends'),
    );
  });

  test('TC-PSH-01 join request and join approved open the group', () {
    expect(route('join_request', 'g1'), const OpenLocation('/groups/g1'));
    expect(route('join_approved', 'g1'), const OpenLocation('/groups/g1'));
  });

  test('TC-PSH-01 new post and reaction open the post', () {
    expect(route('new_post', 'p1'), const OpenLocation('/posts/p1'));
    expect(route('reaction', 'p1'), const OpenLocation('/posts/p1'));
  });

  test('TC-PSH-01 insight ready opens that month; a bad month the list', () {
    expect(
      route('insight_ready', '2026-10'),
      const OpenLocation('/me/insights/2026-10'),
    );
    expect(route('insight_ready', 'oct'), const OpenLocation('/me/insights'));
    expect(route('insight_ready'), const OpenLocation('/me/insights'));
  });

  test('TR-SYN-04 {type: sync} triggers a sync', () {
    expect(route('sync'), const TriggerSync());
  });

  test('an unknown type or a missing id does nothing', () {
    expect(route('promo', 'x'), const IgnorePush());
    expect(route(null), const IgnorePush());
    expect(route('new_post'), const IgnorePush());
    expect(route('join_request', '  '), const IgnorePush());
  });

  test('the data map form reads type and id', () {
    expect(
      pushActionForData({'type': 'new_post', 'id': 'p9'}),
      const OpenLocation('/posts/p9'),
    );
  });
}
