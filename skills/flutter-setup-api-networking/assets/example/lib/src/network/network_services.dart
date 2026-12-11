import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'session.dart';

final class NetworkConfig {
  NetworkConfig(String baseUrl, {this.timeout = const Duration(seconds: 20)})
    : apiBaseUri = Uri.parse(baseUrl) {
    if (apiBaseUri.scheme != 'https' ||
        apiBaseUri.host.isEmpty ||
        apiBaseUri.userInfo.isNotEmpty ||
        apiBaseUri.hasQuery ||
        apiBaseUri.hasFragment) {
      throw ArgumentError('API_BASE_URL must be an HTTPS service URL');
    }
  }

  factory NetworkConfig.fromDefines() =>
      NetworkConfig(const String.fromEnvironment('API_BASE_URL'));

  final Uri apiBaseUri;
  final Duration timeout;
}

final class NetworkServices {
  factory NetworkServices({
    required NetworkConfig config,
    required TokenStore tokenStore,
    String Function()? readLanguageCode,
    void Function(String)? debugLog,
  }) {
    final origin = config.apiBaseUri;
    final api = _client(config, baseUrl: origin.toString());
    final refresh = _client(config, baseUrl: origin.toString());
    final public = _client(config);
    final session = SessionManager(
      tokenStore,
      refresh: (token) => _rotateTokens(refresh, token),
      // These codes are defined by the example contract.
      isRefreshRejected: (error) {
        if (error is! DioException) return false;
        return switch ((error.response?.statusCode, error.response?.data)) {
          (401, _) || (400, {'error': 'invalid_grant'}) => true,
          _ => false,
        };
      },
    );

    if (readLanguageCode != null) {
      api.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            final uri = options.uri;
            if (uri.scheme == origin.scheme &&
                uri.host == origin.host &&
                uri.port == origin.port) {
              options.headers['Accept-Language'] = readLanguageCode();
            }
            handler.next(options);
          },
        ),
      );
    }
    api.interceptors.add(
      BearerAuthInterceptor(api, apiOrigin: origin, session: session),
    );
    if (kDebugMode && debugLog != null) {
      api.interceptors.add(
        InterceptorsWrapper(
          onResponse: (response, handler) {
            debugLog(
              '${response.requestOptions.method} ${response.statusCode}',
            );
            handler.next(response);
          },
          onError: (error, handler) {
            debugLog(
              '${error.requestOptions.method} ${error.response?.statusCode ?? error.type.name}',
            );
            handler.next(error);
          },
        ),
      );
    }
    return NetworkServices._(api, public, refresh, session);
  }

  NetworkServices._(
    this.apiDio,
    this.publicDio,
    this._refreshDio,
    this.session,
  );

  final Dio apiDio;
  final Dio publicDio;
  final Dio _refreshDio;
  final SessionManager session;

  void close() {
    session.dispose();
    apiDio.close(force: true);
    publicDio.close(force: true);
    _refreshDio.close(force: true);
  }
}

Dio _client(NetworkConfig config, {String baseUrl = ''}) => Dio(
  BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: config.timeout,
    sendTimeout: config.timeout,
    receiveTimeout: config.timeout,
    headers: const {'Accept': 'application/json'},
    followRedirects: false,
  ),
);

Future<SessionTokens> _rotateTokens(Dio refresh, String token) async {
  final response = await refresh.post<Object?>(
    '/v1/auth/refresh',
    data: {'refresh_token': token},
  );
  if (response.data case {
    'access_token': final String accessToken,
    'refresh_token': final String refreshToken,
  } when accessToken.isNotEmpty && refreshToken.isNotEmpty) {
    return SessionTokens(accessToken: accessToken, refreshToken: refreshToken);
  }
  throw const FormatException('Invalid refresh response');
}
