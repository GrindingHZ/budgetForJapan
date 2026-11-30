import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/router/deep_links.dart';

/// Spec 12.1 / TR-PSH-10: bolui:// links → app routes.
void main() {
  String? map(String link) => deepLinkLocation(Uri.parse(link));

  test('bolui://friend/<code> opens Add friend with the code (friend QR)', () {
    expect(map('bolui://friend/K7Q2XZ'), '/friends/add?code=K7Q2XZ');
    expect(map('bolui://Friend/K7Q2XZ/'), '/friends/add?code=K7Q2XZ');
    expect(DeepLinks.friendLink('K7Q2XZ'), 'bolui://friend/K7Q2XZ');
    expect(map(DeepLinks.friendLink('a b')), '/friends/add?code=a+b');
  });

  test('the spec 12.1 query form add-friend?code= works too', () {
    expect(map('bolui://add-friend?code=K7Q2XZ'), '/friends/add?code=K7Q2XZ');
    expect(map('bolui://friend?code=K7Q2XZ'), '/friends/add?code=K7Q2XZ');
  });

  test('bolui://post/<id> and bolui://group/<id>', () {
    expect(
      map('bolui://post/0193a1b2-0000-7000-8000-000000000001'),
      '/posts/0193a1b2-0000-7000-8000-000000000001',
    );
    expect(map('bolui://group/g-1'), '/groups/g-1');
  });

  test('a link without an id or with an unknown host goes Home', () {
    expect(map('bolui://post'), '/home');
    expect(map('bolui://post/'), '/home');
    expect(map('bolui://wallet/1'), '/home');
  });

  test('other locations are not deep links (no redirect)', () {
    expect(map('/home'), isNull);
    expect(map('/posts/1'), isNull);
    expect(map('https://example.test/post/1'), isNull);
  });
}
