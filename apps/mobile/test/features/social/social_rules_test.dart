import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/features/friends/domain/rules/friend_code_rules.dart';
import 'package:bolui/features/groups/domain/rules/group_rules.dart';
import 'package:bolui/features/posts/domain/entities/post.dart';
import 'package:bolui/features/posts/domain/rules/share_rules.dart';

void main() {
  group('friend code (BR-FRD-01)', () {
    test('TC-FRD-02 the QR link and the bare code give the code', () {
      expect(FriendCodeRules.parse('bolui://friend/K7Q2MZ9D'), 'K7Q2MZ9D');
      expect(FriendCodeRules.parse('  K7Q2MZ9D '), 'K7Q2MZ9D');
      expect(FriendCodeRules.link('K7Q2MZ9D'), 'bolui://friend/K7Q2MZ9D');
    });

    test('other links, emails and empty values are refused', () {
      expect(FriendCodeRules.parse('bolui://post/abc'), isNull);
      expect(FriendCodeRules.parse('https://evil.example/friend/K7Q2'), isNull);
      expect(FriendCodeRules.parse('mei@example.com'), isNull);
      expect(FriendCodeRules.parse(''), isNull);
      expect(FriendCodeRules.parse('bolui://friend/'), isNull);
    });
  });

  group('groups (BR-GRP-01/02)', () {
    test('names are 1–40 characters after trimming', () {
      expect(GroupRules.nameIssue('  '), GroupNameIssue.empty);
      expect(GroupRules.nameIssue('a' * 40), isNull);
      expect(GroupRules.nameIssue('a' * 41), GroupNameIssue.tooLong);
      expect(GroupRules.nameIssue(' Office Lunch '), isNull);
    });

    test('codes in any case, with or without GRP-, become GRP-XXXX', () {
      expect(GroupRules.normalizeCode('grp-7kq2'), 'GRP-7KQ2');
      expect(GroupRules.normalizeCode('7KQ2'), 'GRP-7KQ2');
      expect(GroupRules.normalizeCode('GRP7KQ2'), 'GRP-7KQ2');
      expect(GroupRules.normalizeCode('Join with GRP-7KQ2'), 'GRP-7KQ2');
      expect(GroupRules.codePattern.hasMatch('GRP-7KQ2'), isTrue);
    });

    test('0, O, 1 and I are not in the code alphabet', () {
      expect(GroupRules.normalizeCode('GRP-0O1I'), isNull);
      expect(GroupRules.normalizeCode('GRP-7KQ'), isNull);
      expect(GroupRules.normalizeCode(''), isNull);
    });
  });

  group('share rules (BR-PST-01..04)', () {
    const friends = PostAudience(friends: true);
    const none = PostAudience(friends: false);

    test('TC-PST-10 a caption of 280 is fine, 281 is too long', () {
      expect(ShareRules.captionTooLong('x' * 280), isFalse);
      expect(ShareRules.captionTooLong('x' * 281), isTrue);
      expect(
        ShareRules.issues(
          ownTransfer: false,
          audience: friends,
          caption: 'x' * 281,
        ),
        [ShareIssue.captionTooLong],
      );
    });

    test('BR-PST-04 at least one audience', () {
      expect(
        ShareRules.issues(ownTransfer: false, audience: none, caption: ''),
        [ShareIssue.noAudience],
      );
      expect(
        ShareRules.issues(
          ownTransfer: false,
          audience: const PostAudience(friends: false, groupIds: ['g1']),
          caption: '',
        ),
        isEmpty,
      );
    });

    test('TC-PST-03 an own transfer is refused', () {
      expect(
        ShareRules.issues(ownTransfer: true, audience: friends, caption: ''),
        [ShareIssue.ownTransfer],
      );
    });

    test('BR-PST-03 a photo of 5 MB is fine, one byte more is not', () {
      expect(
        ShareRules.issues(
          ownTransfer: false,
          audience: friends,
          caption: '',
          photoBytes: 5 * 1024 * 1024,
        ),
        isEmpty,
      );
      expect(
        ShareRules.issues(
          ownTransfer: false,
          audience: friends,
          caption: '',
          photoBytes: 5 * 1024 * 1024 + 1,
        ),
        [ShareIssue.photoTooLarge],
      );
    });

    test('BR-PST-03 the long side shrinks to 1600 px, aspect kept', () {
      expect(ShareRules.targetSize(4000, 3000), (1600, 1200));
      expect(ShareRules.targetSize(3000, 4000), (1200, 1600));
      expect(ShareRules.targetSize(4000, 99), (1600, 39));
      expect(ShareRules.targetSize(1200, 800), (1200, 800));
      expect(ShareRules.fitsEdge(1600, 1600), isTrue);
      expect(ShareRules.fitsEdge(1601, 10), isFalse);
    });
  });
}
