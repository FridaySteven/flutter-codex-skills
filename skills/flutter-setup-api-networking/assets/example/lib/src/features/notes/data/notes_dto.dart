import 'package:freezed_annotation/freezed_annotation.dart';

import '../domain/notes_repository.dart';

part 'notes_dto.freezed.dart';
part 'notes_dto.g.dart';

@Freezed(toJson: false)
abstract class NotesEnvelopeDto with _$NotesEnvelopeDto {
  const factory NotesEnvelopeDto({required NotesPageDto data}) =
      _NotesEnvelopeDto;

  factory NotesEnvelopeDto.fromJson(Map<String, dynamic> json) =>
      _$NotesEnvelopeDtoFromJson(json);
}

@Freezed(toJson: false)
abstract class NotesPageDto with _$NotesPageDto {
  const NotesPageDto._();

  const factory NotesPageDto({
    required List<NoteDto> items,
    String? nextCursor,
  }) = _NotesPageDto;

  factory NotesPageDto.fromJson(Map<String, dynamic> json) =>
      _$NotesPageDtoFromJson(json);

  NotesPage toDomain() => NotesPage(
    notes: items.map((note) => note.toDomain()),
    nextCursor: nextCursor,
  );
}

@Freezed(toJson: false)
abstract class NoteDto with _$NoteDto {
  const NoteDto._();

  const factory NoteDto({required String id, required String title}) = _NoteDto;

  factory NoteDto.fromJson(Map<String, dynamic> json) =>
      _$NoteDtoFromJson(json);

  Note toDomain() => Note(id: id, title: title);
}

@Freezed(fromJson: false, toJson: true)
abstract class CreateNoteDto with _$CreateNoteDto {
  const factory CreateNoteDto({required String title}) = _CreateNoteDto;

  // Retrofit reads this signature before Freezed generates the mixin.
  @override
  Map<String, dynamic> toJson();
}
