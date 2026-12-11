import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import 'notes_dto.dart';

part 'notes_api.g.dart';

@RestApi()
abstract class NotesApi {
  factory NotesApi(Dio dio) = _NotesApi;

  @GET('/v1/notes')
  Future<NotesEnvelopeDto> listNotes(
    @Query('cursor') String? cursor,
    @CancelRequest() CancelToken cancelToken,
  );

  @POST('/v1/notes')
  Future<NoteDto> createNote(@Body() CreateNoteDto body);
}
