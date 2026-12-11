import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

final class SessionTokens {
  const SessionTokens({required this.accessToken, required this.refreshToken});

  final String accessToken;
  final String refreshToken;
}

abstract interface class TokenStore {
  Future<SessionTokens?> read();
  Future<void> write(SessionTokens tokens);
  Future<void> clear();
}

final class SecureTokenStore implements TokenStore {
  SecureTokenStore({required Uri apiBaseUri, FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage(),
      _sessionKey = 'api_session.${Uri.encodeComponent(apiBaseUri.toString())}';

  final String _sessionKey;
  final FlutterSecureStorage _storage;

  @override
  Future<SessionTokens?> read() async {
    final value = await _storage.read(key: _sessionKey);
    if (value == null) return null;

    final json = jsonDecode(value);
    if (json case {
      'accessToken': final String accessToken,
      'refreshToken': final String refreshToken,
    } when accessToken.isNotEmpty && refreshToken.isNotEmpty) {
      return SessionTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
      );
    }
    throw const FormatException('Invalid stored API session');
  }

  @override
  Future<void> write(SessionTokens tokens) => _storage.write(
    key: _sessionKey,
    value: jsonEncode({
      'accessToken': tokens.accessToken,
      'refreshToken': tokens.refreshToken,
    }),
  );

  @override
  Future<void> clear() => _storage.delete(key: _sessionKey);
}

typedef _SessionVersion = ({int generation, int revision});
typedef SessionStatus = ({int generation, bool isSignedIn});

final class _SessionSnapshot {
  const _SessionSnapshot(this.tokens, this.generation, this.revision);

  final SessionTokens tokens;
  final int generation;
  final int revision;

  _SessionVersion get version => (generation: generation, revision: revision);
}

final class SessionManager {
  SessionManager(
    this._store, {
    required Future<SessionTokens> Function(String) refresh,
    required bool Function(Object) isRefreshRejected,
  }) : _refresh = refresh,
       _isRefreshRejected = isRefreshRejected;

  final TokenStore _store;
  final Future<SessionTokens> Function(String) _refresh;
  final bool Function(Object) _isRefreshRejected;

  _SessionSnapshot? _current;
  Future<_SessionSnapshot?>? _refreshFlight;
  Future<void> _storageTail = Future<void>.value();
  final _status = ValueNotifier<SessionStatus>((
    generation: 0,
    isSignedIn: false,
  ));
  int _generation = 0;
  int _revision = 0;
  int _signInAttempt = 0;

  SessionTokens? get current => _current?.tokens;
  ValueListenable<SessionStatus> get status => _status;

  Future<void> restore() async {
    if (_current != null) return;
    final generation = _generation;
    final tokens = await _inStorageOrder(_store.read);
    if (tokens != null && generation == _generation && _current == null) {
      _setCurrent(tokens, generation);
    }
  }

  Future<void> signIn(Future<SessionTokens> Function() authenticate) async {
    final attempt = ++_signInAttempt;
    final tokens = await authenticate();
    if (attempt == _signInAttempt) await setSession(tokens);
  }

  Future<void> setSession(SessionTokens tokens) async {
    final generation = _invalidate();
    final write = _inStorageOrder(() => _store.write(tokens));
    _status.value = (generation: generation, isSignedIn: false);
    await write;
    if (generation == _generation) {
      _setCurrent(tokens, generation);
    }
  }

  Future<void> signOut() {
    final generation = _invalidate();
    final clear = _inStorageOrder(_store.clear);
    _status.value = (generation: generation, isSignedIn: false);
    return clear;
  }

  int _invalidate() {
    _current = null;
    _refreshFlight = null;
    _revision++;
    _signInAttempt++;
    return ++_generation;
  }

  void _setCurrent(SessionTokens tokens, int generation) {
    _current = _SessionSnapshot(tokens, generation, ++_revision);
    _status.value = (generation: generation, isSignedIn: true);
  }

  void dispose() {
    _invalidate();
    _status.dispose();
  }

  // A delayed refresh write must finish before a later sign-out or replacement.
  Future<T> _inStorageOrder<T>(Future<T> Function() operation) {
    final result = _storageTail.then((_) => operation());
    _storageTail = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return result;
  }

  Future<_SessionSnapshot?> _afterUnauthorized(_SessionVersion sent) async {
    final current = _current;
    if (current == null || current.generation != sent.generation) return null;
    if (current.revision != sent.revision) return current;

    final existing = _refreshFlight;
    if (existing != null) return existing;

    final flight = _refreshOwnedSession(current);
    _refreshFlight = flight;
    try {
      return await flight;
    } finally {
      if (identical(_refreshFlight, flight)) _refreshFlight = null;
    }
  }

  Future<_SessionSnapshot?> _refreshOwnedSession(_SessionSnapshot owner) async {
    final SessionTokens refreshed;
    try {
      refreshed = await _refresh(owner.tokens.refreshToken);
    } catch (error) {
      if (!identical(_current, owner)) return null;
      if (_isRefreshRejected(error)) {
        await signOut();
        return null;
      }
      rethrow;
    }

    if (!identical(_current, owner)) return null;
    await _inStorageOrder(() => _store.write(refreshed));
    if (!identical(_current, owner)) return null;

    return _current = _SessionSnapshot(
      refreshed,
      owner.generation,
      ++_revision,
    );
  }
}

final class BearerAuthInterceptor extends Interceptor {
  BearerAuthInterceptor(
    Dio dio, {
    required Uri apiOrigin,
    required SessionManager session,
  }) : _dio = dio,
       _apiOrigin = apiOrigin,
       _session = session {
    if (apiOrigin.scheme != 'https' ||
        apiOrigin.host.isEmpty ||
        apiOrigin.userInfo.isNotEmpty) {
      throw ArgumentError('Bearer auth requires an HTTPS API origin');
    }
  }

  static const skipAuthKey = 'skipAuth';
  static const _requestSnapshotKey = 'bearer.requestSnapshot';
  static const _replayGenerationKey = 'bearer.replayGeneration';

  final Dio _dio;
  final Uri _apiOrigin;
  final SessionManager _session;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra.remove(_requestSnapshotKey);
    options.headers.removeWhere((name, _) {
      final lower = name.toLowerCase();
      return lower == 'authorization' ||
          lower == 'proxy-authorization' ||
          lower == 'cookie';
    });

    final snapshot = _session._current;
    final useBearer =
        options.extra[skipAuthKey] != true && _matchesOrigin(options.uri);
    final replayGeneration = options.extra[_replayGenerationKey];
    if (replayGeneration != null &&
        (!useBearer || snapshot?.generation != replayGeneration)) {
      handler.reject(
        DioException.requestCancelled(
          requestOptions: options,
          reason: 'The API session changed before replay',
        ),
      );
      return;
    }

    if (useBearer && snapshot != null) {
      options.headers['Authorization'] =
          'Bearer ${snapshot.tokens.accessToken}';
      options.extra[_requestSnapshotKey] = snapshot.version;
      options.followRedirects = false;
    }
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    final request = response.requestOptions;
    final sent = request.extra[_requestSnapshotKey];
    if (sent is _SessionVersion && sent.generation != _session._generation) {
      handler.reject(
        DioException.requestCancelled(
          requestOptions: request,
          reason: 'The API session changed before the response arrived',
        ),
      );
      return;
    }
    handler.next(response);
  }

  @override
  void onError(DioException error, ErrorInterceptorHandler handler) async {
    final request = error.requestOptions;
    final sent = request.extra[_requestSnapshotKey];
    final method = request.method.toUpperCase();
    if (error.response?.statusCode != 401 ||
        sent is! _SessionVersion ||
        request.extra.containsKey(_replayGenerationKey) ||
        (method != 'GET' && method != 'HEAD') ||
        request.data != null) {
      handler.next(error);
      return;
    }

    final cancelToken = request.cancelToken;
    final _SessionSnapshot? refreshed;
    try {
      final cancelled = cancelToken?.cancelError;
      if (cancelled != null) {
        handler.reject(cancelled);
        return;
      }

      final refresh = _session._afterUnauthorized(sent);
      refreshed = cancelToken == null
          ? await refresh
          : await Future.any<_SessionSnapshot?>([
              refresh,
              cancelToken.whenCancel.then<_SessionSnapshot?>(
                (error) => throw error,
              ),
            ]);
    } catch (refreshError) {
      final cancelled = cancelToken?.cancelError;
      if (cancelled != null) {
        handler.reject(cancelled);
      } else if (refreshError is DioException) {
        handler.next(refreshError.copyWith(requestOptions: request));
      } else {
        handler.next(
          DioException(
            requestOptions: request,
            error: refreshError,
            message: 'Could not refresh the API session',
          ),
        );
      }
      return;
    }

    if (refreshed == null) {
      handler.next(error);
      return;
    }

    final replay = request.copyWith(
      extra: {...request.extra, _replayGenerationKey: refreshed.generation},
    );
    try {
      handler.resolve(await _dio.fetch<dynamic>(replay));
    } on DioException catch (replayError) {
      handler.reject(replayError);
    }
  }

  bool _matchesOrigin(Uri uri) =>
      uri.userInfo.isEmpty &&
      uri.scheme == _apiOrigin.scheme &&
      uri.host == _apiOrigin.host &&
      uri.port == _apiOrigin.port;
}
