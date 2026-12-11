import '../../../../network/api_failure.dart';
import '../../domain/notes_repository.dart';

sealed class NotesState {
  const NotesState();
}

final class NotesInitial extends NotesState {
  const NotesInitial();
}

final class NotesLoading extends NotesState {
  const NotesLoading();
}

final class NotesLoaded extends NotesState {
  const NotesLoaded(this.page);

  final NotesPage page;
}

final class NotesFailed extends NotesState {
  const NotesFailed(this.failure);

  final ApiFailure failure;
}
