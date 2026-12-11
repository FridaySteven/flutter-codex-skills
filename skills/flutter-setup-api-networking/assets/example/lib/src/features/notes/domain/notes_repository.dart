import 'request_cancellation.dart';

export 'request_cancellation.dart';

abstract interface class NotesRepository {
  Future<NotesPage> listNotes({
    String? cursor,
    RequestCancellation? cancellation,
  });

  Future<Note> createNote({required String title});
}

final class Note {
  const Note({required this.id, required this.title});

  final String id;
  final String title;
}

final class NotesPage {
  NotesPage({required Iterable<Note> notes, this.nextCursor})
    : notes = List.unmodifiable(notes);

  final List<Note> notes;
  final String? nextCursor;
}
