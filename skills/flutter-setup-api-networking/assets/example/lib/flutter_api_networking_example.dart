import 'src/features/notes/data/api_notes_repository.dart';
import 'src/features/notes/data/notes_api.dart';
import 'src/features/notes/presentation/bloc/notes_bloc.dart';
import 'src/network/network_services.dart';
import 'src/network/session_api.dart';

export 'src/features/notes/domain/notes_repository.dart';
export 'src/features/notes/presentation/bloc/notes_bloc.dart';
export 'src/network/api_failure.dart';
export 'src/network/network_services.dart';
export 'src/network/session.dart';

NotesBloc createNotesBloc(NetworkServices services) =>
    NotesBloc(ApiNotesRepository(NotesApi(services.apiDio)));

Future<void> signIn(
  NetworkServices services, {
  required String email,
  required String password,
}) => services.session.signIn(() async {
  final result = await SessionApi(
    services.apiDio,
  ).signIn(SignInBody(email: email, password: password));
  return result.toDomain();
});
