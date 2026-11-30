import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/push/push_inbox.dart';

void main() {
  test('a tap before anyone listens is kept once (getInitialMessage)', () {
    final inbox = PushInbox();
    addTearDown(inbox.dispose);
    inbox.addOpened(const PushMessage({'type': 'new_post', 'id': 'p1'}));
    expect(inbox.takePendingOpen()?.id, 'p1');
    expect(inbox.takePendingOpen(), isNull);
  });

  test('with a listener taps and foreground messages are streamed', () async {
    final inbox = PushInbox();
    addTearDown(inbox.dispose);
    final opened = <String?>[];
    final shown = <String?>[];
    inbox.opened.listen((m) => opened.add(m.type));
    inbox.foreground.listen((m) => shown.add(m.title));
    inbox
      ..addOpened(const PushMessage({'type': 'reaction', 'id': 'p1'}))
      ..addForeground(const PushMessage({'type': 'new_post'}, title: 'Mei'));
    await Future<void>.delayed(Duration.zero);
    expect(opened, ['reaction']);
    expect(shown, ['Mei']);
    expect(inbox.takePendingOpen(), isNull);
  });
}
