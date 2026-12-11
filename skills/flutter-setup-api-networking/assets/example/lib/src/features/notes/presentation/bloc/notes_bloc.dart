import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../network/api_failure.dart';
import '../../domain/notes_repository.dart';
import 'notes_event.dart';
import 'notes_state.dart';

export 'notes_event.dart';
export 'notes_state.dart';

final class NotesBloc extends Bloc<NotesEvent, NotesState> {
  NotesBloc(this._repository) : super(const NotesInitial()) {
    on<NotesRequested>(_onRequested);
  }

  final NotesRepository _repository;
  RequestCancellation? _activeRequest;

  Future<void> _onRequested(
    NotesRequested event,
    Emitter<NotesState> emit,
  ) async {
    if (isClosed) return;
    _activeRequest?.cancel();
    final request = RequestCancellation();
    _activeRequest = request;
    emit(const NotesLoading());
    try {
      final page = await _repository.listNotes(
        cursor: event.cursor,
        cancellation: request,
      );
      if (_isCurrent(request, emit)) emit(NotesLoaded(page));
    } on ApiFailure catch (failure) {
      if (_isCurrent(request, emit) &&
          failure.kind != ApiFailureKind.cancelled) {
        emit(NotesFailed(failure));
      }
    } finally {
      if (identical(_activeRequest, request)) _activeRequest = null;
    }
  }

  bool _isCurrent(RequestCancellation request, Emitter<NotesState> emit) =>
      identical(_activeRequest, request) &&
      !request.isCancelled &&
      !emit.isDone;

  @override
  Future<void> close() {
    _activeRequest?.cancel();
    _activeRequest = null;
    return super.close();
  }
}
