import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_api_networking_example/flutter_api_networking_example.dart';
import 'package:flutter_api_networking_example/src/features/notes/data/api_notes_repository.dart';
import 'package:flutter_api_networking_example/src/features/notes/data/notes_api.dart';
import 'package:flutter_api_networking_example/src/features/notes/data/notes_dto.dart';
import 'package:flutter_api_networking_example/src/network/session_api.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

const _old = SessionTokens(accessToken: 'old', refreshToken: 'refresh-old');
const _new = SessionTokens(accessToken: 'new', refreshToken: 'refresh-new');
const _origin = 'https://api.example.test';

void main() {
  test(
    'decoded DTOs protect lists and preserve original values during edits',
    () {
      final page = NotesPageDto.fromJson({
        'items': [
          {'id': '001', 'title': 'First'},
        ],
      });
      expect(page.nextCursor, isNull);
      final edited = page.items.single.copyWith(title: 'Changed');
      expect(edited.id, '001');
      expect(page.items.single.title, 'First');
      expect(() => page.items.add(edited), throwsUnsupportedError);
    },
  );

  test('malformed nested note is an invalid response', () async {
    final dio = Dio(BaseOptions(baseUrl: _origin));
    addTearDown(() => dio.close(force: true));
    dio.httpClientAdapter = _Adapter(
      (_) async => _json(200, {
        'data': {
          'items': [
            {'id': 1, 'title': 'Wrong type'},
          ],
        },
      }),
    );
    await expectLater(
      ApiNotesRepository(NotesApi(dio)).listNotes(),
      throwsA(
        isA<ApiFailure>().having(
          (error) => error.kind,
          'kind',
          ApiFailureKind.invalidResponse,
        ),
      ),
    );
  });

  test(
    'refresh uses the contract keys and credential DTOs hide their fields',
    () async {
      const login = SignInBody(
        email: 'hidden@example.test',
        password: 'secret-pass',
      );
      const body = RefreshBody(refreshToken: 'secret-old');
      final dio = Dio(BaseOptions(baseUrl: _origin));
      addTearDown(() => dio.close(force: true));
      dio.httpClientAdapter = _Adapter((request) async {
        expect(request.method, 'POST');
        expect(request.uri.toString(), '$_origin/v1/auth/refresh');
        expect(request.headers['Authorization'], isNull);
        expect(request.data, {'refresh_token': 'secret-old'});
        return _json(200, {
          'access_token': 'secret-access',
          'refresh_token': 'secret-new',
        });
      });
      final result = await RefreshApi(dio).rotate(body);
      expect(result.toDomain().accessToken, 'secret-access');
      expect(result.toDomain().refreshToken, 'secret-new');
      expect(login.toString(), isNot(contains('hidden@example.test')));
      for (final dto in [login, body, result]) {
        expect(dto.toString(), isNot(contains('secret-')));
      }
      expect(
        () => result.copyWith(accessToken: '').toDomain(),
        throwsFormatException,
      );
    },
  );

  test(
    'generated Retrofit routes, headers, JSON, and BLoC work together',
    () async {
      final store = _Store(_old);
      final services = NetworkServices(
        config: NetworkConfig(_origin),
        tokenStore: store,
        readLanguageCode: () => 'ms',
      );
      addTearDown(services.close);
      await services.session.restore();
      services.apiDio.httpClientAdapter = _Adapter((request) async {
        switch ((request.method, request.uri.path)) {
          case ('POST', '/v1/auth/login'):
            expect(request.headers['Authorization'], isNull);
            expect(request.data, {
              'email': 'demo@example.test',
              'password': 'example',
            });
            return _json(200, {
              'access_token': 'new',
              'refresh_token': 'refresh-new',
            });
          case ('GET', '/v1/notes'):
            expect(request.headers['Authorization'], 'Bearer new');
            expect(request.headers['Accept-Language'], 'ms');
            expect(request.uri.queryParameters['cursor'], 'next + page');
            return _json(200, {
              'data': {
                'items': [
                  {'id': 'n1', 'title': 'First'},
                ],
                'next_cursor': 'following',
              },
            });
          case ('POST', '/v1/notes'):
            expect(request.data, {'title': ' '});
            return _json(422, {
              'errors': {
                'title': ['Required'],
              },
            });
          default:
            throw StateError('Unexpected route');
        }
      });

      await signIn(services, email: 'demo@example.test', password: 'example');
      expect(store.tokens?.refreshToken, 'refresh-new');

      final bloc = createNotesBloc(services);
      addTearDown(bloc.close);
      final loaded = bloc.stream.firstWhere((state) => state is NotesLoaded);
      bloc.add(const NotesRequested(cursor: 'next + page'));
      final state = await loaded as NotesLoaded;
      expect(state.page.notes.single.title, 'First');
      expect(state.page.nextCursor, 'following');

      final notes = ApiNotesRepository(NotesApi(services.apiDio));
      await expectLater(
        notes.createNote(title: ' '),
        throwsA(
          isA<ApiFailure>()
              .having(
                (failure) => failure.kind,
                'kind',
                ApiFailureKind.validation,
              )
              .having((failure) => failure.fieldErrors['title'], 'title', [
                'Required',
              ]),
        ),
      );
    },
  );

  test(
    'simultaneous 401s share one refresh and retain session generation',
    () async {
      final second401 = Completer<void>();
      final store = _Store(_old);
      var expiredCalls = 0;
      var retries = 0;
      var refreshes = 0;
      final session = SessionManager(
        store,
        refresh: (token) async {
          expect(token, 'refresh-old');
          refreshes++;
          await second401.future;
          return _new;
        },
        isRefreshRejected: (_) => false,
      );
      final client = _authenticatedClient(session, (request) async {
        expect(request.followRedirects, isFalse);
        if (request.headers['Authorization'] == 'Bearer old') {
          if (++expiredCalls == 2) second401.complete();
          return _json(401);
        }
        expect(request.headers['Authorization'], 'Bearer new');
        retries++;
        return _json(200);
      });
      await session.restore();
      final status = session.status.value;

      await Future.wait([client.get('/one'), client.get('/two')]);
      expect([expiredCalls, refreshes, retries], [2, 1, 2]);
      expect(store.tokens?.refreshToken, 'refresh-new');
      expect(session.status.value, status);
    },
  );

  test('old results are cancelled after a change of account', () async {
    final requested = Completer<void>();
    final response = Completer<ResponseBody>();
    final session = SessionManager(
      _Store(_old),
      refresh: (_) async => _new,
      isRefreshRejected: (_) => false,
    );
    final client = _authenticatedClient(session, (_) {
      requested.complete();
      return response.future;
    });
    await session.restore();
    final previousGeneration = session.status.value.generation;
    final pending = client.get('/notes');
    final checked = expectLater(
      pending,
      throwsA(_dioType(DioExceptionType.cancel)),
    );
    await requested.future;
    await session.setSession(_new);
    response.complete(_json(200));
    await checked;
    expect(session.status.value.generation, isNot(previousGeneration));
  });

  test('superseding a BLoC load cancels only its Retrofit request', () async {
    final services = NetworkServices(
      config: NetworkConfig(_origin),
      tokenStore: _Store(_old),
    );
    addTearDown(services.close);
    await services.session.restore();
    final adapterStarted = Completer<void>();
    final cancelled = Completer<void>();
    final obsoleteResponse = Completer<ResponseBody>();

    services.apiDio.httpClientAdapter = _Adapter(
      (options) async {
        if (options.queryParameters['cursor'] == 'old') {
          adapterStarted.complete();
          return obsoleteResponse.future;
        }
        return _json(200, {
          'data': {'items': [], 'next_cursor': 'current'},
        });
      },
      onCancel: (options, cancel) {
        if (options.queryParameters['cursor'] == 'old') {
          unawaited(cancel.then((_) => cancelled.complete()));
        }
      },
    );
    final bloc = createNotesBloc(services);
    addTearDown(bloc.close);
    final loaded = bloc.stream.firstWhere((state) => state is NotesLoaded);
    bloc.add(const NotesRequested(cursor: 'old'));
    await adapterStarted.future;
    bloc.add(const NotesRequested());
    await cancelled.future;
    obsoleteResponse.complete(
      _json(200, {
        'data': {'items': [], 'next_cursor': 'obsolete'},
      }),
    );
    final state = await loaded as NotesLoaded;
    expect(state.page.nextCursor, 'current');
  });

  test('cancelled requests do not replay after a shared refresh', () async {
    final requested = Completer<void>();
    final otherRequested = Completer<void>();
    final refresh = Completer<SessionTokens>();
    final store = _Store(_old);
    final token = CancelToken();
    var requests = 0;
    final session = SessionManager(
      store,
      refresh: (_) {
        requested.complete();
        return refresh.future;
      },
      isRefreshRejected: (_) => false,
    );
    final client = _authenticatedClient(session, (request) async {
      requests++;
      if (request.headers['Authorization'] != 'Bearer old') return _json(200);
      if (request.path == '/other') otherRequested.complete();
      return _json(401);
    });
    await session.restore();
    final pending = client.get('/notes', cancelToken: token);
    final checked = expectLater(
      pending,
      throwsA(_dioType(DioExceptionType.cancel)),
    );
    await requested.future;
    final active = client.get('/other');
    await otherRequested.future;
    token.cancel();
    await checked;
    refresh.complete(_new);
    await active;
    expect(requests, 3);
    expect(store.tokens?.accessToken, 'new');
  });

  test('sign-out supersedes pending sign-in and refresh responses', () async {
    final refreshing = Completer<void>();
    final refresh = Completer<SessionTokens>();
    final signingIn = Completer<SessionTokens>();
    final store = _Store(_old);
    final session = SessionManager(
      store,
      refresh: (_) {
        refreshing.complete();
        return refresh.future;
      },
      isRefreshRejected: (_) => false,
    );
    final client = _authenticatedClient(session, (_) async => _json(401));
    await session.restore();
    final login = session.signIn(() => signingIn.future);
    final request = expectLater(
      client.get('/notes'),
      throwsA(_dioType(DioExceptionType.badResponse)),
    );
    await refreshing.future;
    await session.signOut();
    signingIn.complete(_new);
    refresh.complete(_new);
    await Future.wait([login, request]);
    expect(store.tokens, isNull);
    expect(session.status.value.isSignedIn, isFalse);
  });

  test('a second 401 ends replay without another refresh', () async {
    var refreshes = 0;
    var requests = 0;
    final session = SessionManager(
      _Store(_old),
      refresh: (_) async {
        refreshes++;
        return _new;
      },
      isRefreshRejected: (_) => false,
    );
    final client = _authenticatedClient(session, (_) async {
      requests++;
      return _json(401);
    });
    await session.restore();
    await expectLater(
      client.get('/notes'),
      throwsA(_dioType(DioExceptionType.badResponse)),
    );
    expect([refreshes, requests], [1, 2]);
  });

  test('secure storage keeps environments separate', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final production = SecureTokenStore(apiBaseUri: Uri.parse(_origin));
    final staging = SecureTokenStore(
      apiBaseUri: Uri.parse('https://staging.example.test'),
    );
    await production.write(_old);
    expect(await staging.read(), isNull);
    await staging.write(_new);
    await staging.clear();
    expect((await production.read())?.accessToken, 'old');
    expect(await staging.read(), isNull);
  });

  test(
    'transient refresh errors preserve the session and terminal rejection clears it',
    () async {
      final store = _Store(_old);
      final outage = DioException.connectionError(
        requestOptions: RequestOptions(),
        reason: 'offline',
      );
      final rejected = StateError('refresh rejected');
      Object refreshError = outage;
      final session = SessionManager(
        store,
        refresh: (_) async => throw refreshError,
        isRefreshRejected: (error) => identical(error, rejected),
      );
      final client = _authenticatedClient(session, (_) async => _json(401));
      await session.restore();

      await expectLater(
        client.get('/notes'),
        throwsA(_dioType(DioExceptionType.connectionError)),
      );
      expect(store.tokens, same(_old));
      expect(session.status.value.isSignedIn, isTrue);

      refreshError = rejected;
      await expectLater(
        client.get('/notes'),
        throwsA(_dioType(DioExceptionType.badResponse)),
      );
      expect(store.tokens, isNull);
      expect(session.status.value.isSignedIn, isFalse);
    },
  );

  test(
    'foreign URLs lose credentials and unsafe methods are not replayed',
    () async {
      var requests = 0;
      final session = SessionManager(
        _Store(_old),
        refresh: (_) async {
          throw StateError('Refresh must never run');
        },
        isRefreshRejected: (_) => false,
      );
      final client = _authenticatedClient(session, (request) async {
        requests++;
        if (request.uri.host == 'other.example.test') {
          expect(request.headers['Authorization'], isNull);
          expect(request.headers['Cookie'], isNull);
        }
        return _json(401);
      });
      await session.restore();
      await expectLater(
        client.get(
          'https://other.example.test/notes',
          options: Options(
            headers: {'AUTHORIZATION': 'secret', 'Cookie': 'secret'},
          ),
        ),
        throwsA(_dioType(DioExceptionType.badResponse)),
      );
      await expectLater(
        client.post('/notes', data: {'title': 'First'}),
        throwsA(_dioType(DioExceptionType.badResponse)),
      );
      expect(requests, 2);
    },
  );
}

Dio _authenticatedClient(
  SessionManager session,
  Future<ResponseBody> Function(RequestOptions) send,
) {
  final client = Dio(BaseOptions(baseUrl: _origin));
  client.interceptors.add(
    BearerAuthInterceptor(
      client,
      apiOrigin: Uri.parse(_origin),
      session: session,
    ),
  );
  client.httpClientAdapter = _Adapter(send);
  addTearDown(session.dispose);
  addTearDown(() => client.close(force: true));
  return client;
}

Matcher _dioType(DioExceptionType type) =>
    isA<DioException>().having((error) => error.type, 'type', type);

ResponseBody _json(int status, [Map<String, Object?> data = const {}]) =>
    ResponseBody.fromString(
      jsonEncode(data),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

final class _Adapter implements HttpClientAdapter {
  _Adapter(this.send, {this.onCancel});

  final Future<ResponseBody> Function(RequestOptions) send;
  final void Function(RequestOptions, Future<void>)? onCancel;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    if (cancelFuture != null) onCancel?.call(options, cancelFuture);
    return send(options);
  }

  @override
  void close({bool force = false}) {}
}

final class _Store implements TokenStore {
  _Store(this.tokens);

  SessionTokens? tokens;

  @override
  Future<void> clear() async => tokens = null;

  @override
  Future<SessionTokens?> read() async => tokens;

  @override
  Future<void> write(SessionTokens value) async => tokens = value;
}
