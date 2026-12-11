import 'package:dio/dio.dart';
import 'package:json_annotation/json_annotation.dart';

import '../../../network/api_failure.dart';
import '../../../network/dio_api_failure.dart';
import '../domain/notes_repository.dart';
import 'notes_api.dart';
import 'notes_dto.dart';

final class ApiNotesRepository implements NotesRepository {
  const ApiNotesRepository(this._api);

  final NotesApi _api;

  @override
  Future<NotesPage> listNotes({
    String? cursor,
    RequestCancellation? cancellation,
  }) async {
    final cancelToken = CancelToken();
    final detach = cancellation?.listen(cancelToken.cancel);
    try {
      final response = await _call(() => _api.listNotes(cursor, cancelToken));
      if (cancelToken.isCancelled) {
        throw const ApiFailure(ApiFailureKind.cancelled);
      }
      return response.data.toDomain();
    } finally {
      detach?.call();
    }
  }

  @override
  Future<Note> createNote({required String title}) async {
    final response = await _call(
      () => _api.createNote(CreateNoteDto(title: title)),
    );
    return response.toDomain();
  }

  Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      throw apiFailureFromDio(error);
    } on CheckedFromJsonException {
      throw const ApiFailure.invalidResponse();
    } on TypeError {
      // Retrofit checks the top-level response type before decoding the DTO.
      throw const ApiFailure.invalidResponse();
    }
  }
}
