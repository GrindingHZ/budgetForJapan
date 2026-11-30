/// What a change gives back so the user can take it back for a short time.
/// [undo] restores the rows. [changed] is how many rows the Undo puts back,
/// for a message that says what Undo does. (Koban `Undoable`)
class Undoable {
  const Undoable({required this.undo, this.changed = 0});

  final int changed;
  final Future<void> Function() undo;
}
