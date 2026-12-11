sealed class NotesEvent {
  const NotesEvent();
}

final class NotesRequested extends NotesEvent {
  const NotesRequested({this.cursor});

  final String? cursor;
}
