import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../error/failure.dart';
import '../l10n/l10n.dart';
import '../network/api_error.dart';
import '../theme/tokens.dart';
import '../utils/periods.dart';

/// Where a social error happened; the same code can mean different things
/// (GROUP_LIMIT_REACHED is "you" when creating, "them" when approving).
enum SocialAction {
  general,
  friendRequest,
  friendAnswer,
  groupCreate,
  groupJoin,
  groupApprove,
  groupOwner,
  post,
  reaction,
}

/// The text of a social error, by contract code (TR-API-04: codes, never
/// messages).
abstract final class SocialErrors {
  static final _day = DateFormat('d MMM', 'en_US');

  static String text(
    AppLocalizations l,
    Object error, {
    SocialAction action = SocialAction.general,
  }) {
    if (error is NetworkFailure) return l.errOffline;
    if (error is! ApiFailure) return l.errGeneric('UNEXPECTED');
    final code = error.code;
    switch (code) {
      case ApiErrorCode.requestExists:
        if (action == SocialAction.groupJoin) return l.errJoinRequestExists;
        final retry = error.details['retryAfter'];
        if (retry is String) {
          final t = DateTime.tryParse(retry);
          if (t != null) {
            return l.errRequestExistsRetry(_day.format(Myt.wall(t.toUtc())));
          }
        }
        return l.errRequestExists;
      case ApiErrorCode.alreadyFriends:
        return l.errAlreadyFriends;
      case ApiErrorCode.friendLimitReached:
        return error.details['who'] == 'them'
            ? l.errFriendLimitThem
            : l.errFriendLimitYou;
      case ApiErrorCode.blocked:
        return l.errBlocked;
      case ApiErrorCode.groupFull:
        return l.errGroupFull;
      case ApiErrorCode.groupLimitReached:
        return action == SocialAction.groupApprove
            ? l.errGroupLimitThem
            : l.errGroupLimitYou;
      case ApiErrorCode.requestExpired:
        return l.errRequestExpired;
      case ApiErrorCode.alreadyMember:
        return l.errAlreadyMember;
      case ApiErrorCode.paymentNotSynced:
        return l.errPaymentNotSynced;
      case ApiErrorCode.payloadTooLarge:
        return l.errPhotoTooLarge;
      case ApiErrorCode.forbidden:
        return action == SocialAction.groupOwner ||
                action == SocialAction.groupApprove
            ? l.errOwnerOnly
            : l.errForbidden;
      case ApiErrorCode.usernameRequired || ApiErrorCode.consentRequired:
        return l.errUsernameRequired;
      case ApiErrorCode.rateLimited:
        return l.errRateLimited;
      case ApiErrorCode.notFound:
        return switch (action) {
          SocialAction.friendRequest => l.errFriendNotFound,
          SocialAction.friendAnswer ||
          SocialAction.groupApprove => l.errRequestGone,
          SocialAction.groupJoin => l.errGroupCodeNotFound,
          SocialAction.post || SocialAction.reaction => l.errPostGone,
          _ => l.errNotFound,
        };
      case ApiErrorCode.validationFailed:
        return l.errValidation;
    }
    if (error.statusCode >= 500) return l.errServer;
    return l.errGeneric(code);
  }
}

final _running = <Object>{};

/// Runs one social action: a failure shows its text in a snack bar; a
/// [success] text shows when it worked. Returns the value, or null on error.
/// While an action with the same [once] key runs, another one returns null at
/// once: a double tap on Accept would otherwise send a second request that
/// fails and replaces the success message with an error.
Future<T?> runSocialAction<T>(
  BuildContext context,
  Future<T> Function() action, {
  SocialAction kind = SocialAction.general,
  String? success,
  Object? once,
}) async {
  if (once != null && !_running.add(once)) return null;
  final messenger = ScaffoldMessenger.maybeOf(context);
  final l = context.l10n;
  final c = context.colors;
  // Toast look (core/widgets/ui/toast.dart), shown through the messenger
  // taken before the await: the row that started the action may be gone.
  void toast(String text, {bool error = false}) => messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            if (error) ...[
              Icon(
                PhosphorIconsFill.warningCircle,
                size: AppSize.iconM - 4,
                color: c.fgNegative,
              ),
              const SizedBox(width: AppSpace.s12),
            ],
            Expanded(child: Text(text)),
          ],
        ),
      ),
    );
  try {
    final v = await action();
    if (success != null) toast(success);
    return v;
  } catch (e) {
    toast(SocialErrors.text(l, e, action: kind), error: true);
    return null;
  } finally {
    if (once != null) _running.remove(once);
  }
}

/// A yes/no dialog. True when the user confirmed.
Future<bool> confirmSocial(
  BuildContext context, {
  required String title,
  String? body,
  required String confirm,
  bool danger = false,
}) async {
  final l = context.l10n;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: body == null ? null : Text(body),
      actions: [
        TextButton(
          key: const Key('social-confirm-cancel'),
          onPressed: () => Navigator.pop(context, false),
          child: Text(l.cancel),
        ),
        TextButton(
          key: const Key('social-confirm-ok'),
          style: danger
              ? TextButton.styleFrom(foregroundColor: context.colors.fgNegative)
              : null,
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirm),
        ),
      ],
    ),
  );
  return ok ?? false;
}
