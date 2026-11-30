import '../../../posts/domain/entities/post.dart';

/// What a tap on a reaction pill does (BR-REA-01): one reaction per viewer;
/// another kind replaces it; the same kind again removes it.
class ReactionTap {
  const ReactionTap({required this.next, required this.remove});

  /// The state to show at once (optimistic).
  final ReactionState next;

  /// True: DELETE /v1/posts/{id}/reaction; false: PUT {kind}.
  final bool remove;
}

abstract final class ReactionToggle {
  static ReactionTap tap(ReactionState current, ReactionKind tapped) {
    final mine = current.mine;
    if (mine == tapped) {
      return ReactionTap(
        next: ReactionState(counts: current.counts.add(tapped, -1)),
        remove: true,
      );
    }
    var counts = current.counts;
    if (mine != null) counts = counts.add(mine, -1);
    return ReactionTap(
      next: ReactionState(counts: counts.add(tapped, 1), mine: tapped),
      remove: false,
    );
  }
}
