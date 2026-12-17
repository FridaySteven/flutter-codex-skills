# Example for a Flutter app with two flavors

Add `"ENABLE_APP_LOGGING": true` to both `config/staging.json` and `config/production.json` to enable their debug logs. Rebuild with the matching config. These commands assume both native flavors already exist.

```sh
flutter run --debug --flavor staging --dart-define-from-file=config/staging.json
flutter run --debug --flavor production --dart-define-from-file=config/production.json
```

In `app_logger.dart`, use a lazy field builder so a disabled logger skips both field construction and output. The same constructor can accept a recording sink for tests.

```dart
import 'dart:convert';

import 'package:flutter/foundation.dart';

class AppLogger {
  AppLogger.fromEnvironment({void Function(String)? sink})
    : _sink = kDebugMode && const bool.fromEnvironment('ENABLE_APP_LOGGING')
          ? sink ?? debugPrint
          : null;

  final void Function(String)? _sink;

  bool get enabled => _sink != null;

  void event(String name, Map<String, Object?> Function() fields) {
    final sink = _sink;
    if (sink == null) return;
    try {
      sink(jsonEncode({...fields(), 'event': name}));
    } catch (_) {
      // Field formatting and console failures must leave the app operation intact.
    }
  }
}
```

In `http_logging.dart`, call `addHttpLogging` once when constructing each Dio client you intend to log. A caller can set `Options(extra: {'log.route': 'products.list'})` using a fixed route label to keep URLs and payloads out of console output.

```dart
import 'package:dio/dio.dart';

import 'app_logger.dart';

typedef _Attempt = ({int id, Stopwatch elapsed});

void addHttpLogging(Dio dio, AppLogger logger) {
  if (!logger.enabled) return;
  const attemptKey = 'app_logging.attempt';
  var nextId = 0;

  void record(
    String event,
    RequestOptions request, {
    int? status,
    String? errorType,
  }) {
    logger.event(event, () {
      final attempt = request.extra[attemptKey] as _Attempt?;
      return {
        'requestId': attempt?.id ?? ++nextId,
        'method': request.method,
        'route': request.extra['log.route'] ?? 'unlabeled',
        if (attempt != null) 'elapsedMs': attempt.elapsed.elapsedMilliseconds,
        if (status != null) 'status': status,
        if (errorType != null) 'errorType': errorType,
      };
    });
  }

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (request, handler) {
        request.extra[attemptKey] = (
          id: ++nextId,
          elapsed: Stopwatch()..start(),
        );
        record('http.request', request);
        handler.next(request);
      },
      onResponse: (response, handler) {
        record(
          'http.response',
          response.requestOptions,
          status: response.statusCode,
        );
        handler.next(response);
      },
      onError: (error, handler) {
        record(
          'http.error',
          error.requestOptions,
          status: error.response?.statusCode,
          errorType: error.type.name,
        );
        handler.next(error);
      },
    ),
  );
}
```

Create one `AppLogger.fromEnvironment()` at startup and pass it to the HTTP factory, notification handlers, and connectivity service. For Firebase Messaging, call `logNotification` from the handlers already processing foreground, opened, and cold-start messages, using a fixed value for `source`. Register the top-level background handler with `FirebaseMessaging.onBackgroundMessage(handleBackgroundMessage)` during normal Firebase setup, regardless of the flag. If the app already has a background handler, add the logging call to it.

```dart
import 'package:firebase_messaging/firebase_messaging.dart';

import 'app_logger.dart';

void logNotification(AppLogger logger, RemoteMessage message, String source) {
  logger.event(
    'notification.received',
    () => {'source': source, 'hasDisplayContent': message.notification != null},
  );
}

@pragma('vm:entry-point')
Future<void> handleBackgroundMessage(RemoteMessage message) async {
  logNotification(AppLogger.fromEnvironment(), message, 'background');
  // Continue existing background processing and Firebase setup as required.
}
```

Use the same logger for lifecycle events and from the connectivity service after it accepts a status transition. Capture `previousStatus` before updating the state. Use the service's enum names and a fixed source label.

```dart
logger.event('app.started', () => {'flavor': flavor});

logger.event('internet.status_changed', () => {
  'previous': previousStatus.name,
  'current': currentStatus.name,
  'source': source,
});
```
