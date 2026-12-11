import 'package:json_annotation/json_annotation.dart';

import '../domain/notes_repository.dart';

part 'notes_dto.g.dart';

@JsonSerializable(checked: true, createToJson: false)
final class NotesEnvelopeDto {
  const NotesEnvelopeDto({required this.data});

  factory NotesEnvelopeDto.fromJson(Map<String, dynamic> json) =>
      _$NotesEnvelopeDtoFromJson(json);

  final NotesPageDto data;
}

@JsonSerializable(checked: true, createToJson: false)
final class NotesPageDto {
  const NotesPageDto({required this.items, this.nextCursor});

  factory NotesPageDto.fromJson(Map<String, dynamic> json) =>
      _$NotesPageDtoFromJson(json);

  final List<NoteDto> items;

  @JsonKey(name: 'next_cursor')
  final String? nextCursor;

  NotesPage toDomain() => NotesPage(
    notes: items.map((note) => note.toDomain()),
    nextCursor: nextCursor,
  );
}

@JsonSerializable(checked: true, createToJson: false)
final class NoteDto {
  const NoteDto({required this.id, required this.title});

  factory NoteDto.fromJson(Map<String, dynamic> json) =>
      _$NoteDtoFromJson(json);

  final String id;
  final String title;

  Note toDomain() => Note(id: id, title: title);
}

@JsonSerializable(createFactory: false)
final class CreateNoteDto {
  const CreateNoteDto({required this.title});

  final String title;

  Map<String, dynamic> toJson() => _$CreateNoteDtoToJson(this);
}
