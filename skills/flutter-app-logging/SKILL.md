---
name: flutter-app-logging
description: Implement or review debug-only Flutter console loggers for HTTP and Dio, notification delivery and Firebase Messaging, internet reachability, and related app lifecycle events. Use when wiring or troubleshooting logging flags across staging and production builds.
---

# Flutter App Logging

## Gate all diagnostics by build mode and config

- Trace the app's flavor launch commands, typed configuration, dependency wiring, and existing sinks. Reuse its logger and naming conventions. Keep shared diagnostics in core and inject the logger into the services, adapters, and BLoCs that own the events.
- Read a boolean from the matching flavor config. Reuse a key such as `ENABLE_NETWORK_LOGGING` when it already controls app diagnostics. Use `ENABLE_APP_LOGGING` for a new shared switch and default a missing flag to `false`.
- Use one authoritative predicate in runtime wiring, `kDebugMode && config.enableAppLogging`, with the project's actual field name. Apply it when creating or registering sinks, interceptors, and stream observers. Any category-specific flag can only narrow this gate. `!kReleaseMode` still allows profile builds. Remove or disregard any legacy override that can enable diagnostics in profile or release.
- Apply the same gate to staging and production. Set the flag to `true` in each flavor whose debug build should log. Use its matching `--flavor` and `--dart-define-from-file` settings and rebuild after changing a compile-time define. Keep the selected environment and native identity consistent.
- Construct an inactive logger or omit diagnostics when the gate is closed. Skip expensive field construction, serialization, and stream wrapping on that path. Route existing `print`, `debugPrint`, `developer.log`, and logger package calls through the shared gate when they are part of the diagnostics in scope. Apply the predicate to every runtime constructor, including those that accept an injected sink.

## Instrument the event owner

- **Network.** Instrument each intended API or public client once in its factory. Log a request ID, method, sanitized route, then status or error type and elapsed time using the same ID. Make retries distinguishable. Keep interceptor forwarding, response values, and cancellation intact if logging fails. If byte counts or chunk events are needed, observe the existing stream lazily as it is consumed and preserve its bytes, errors, backpressure, and cancellation. Avoid independent reads of multipart uploads or streaming responses.
- **Notifications.** Log permission results, token readiness or revocation outcomes, and foreground, background, opened, and cold-start delivery with a `source` field. Record display or registration failures at their owner. When using Firebase Messaging, keep the background handler a top-level entry point and reconstruct the gated logger from the same compile-time config inside the callback. Keep diagnostics independent of routing, display, and registration.
- **Internet.** Log accepted transitions and probe outcomes in the existing connectivity or reachability service. Include previous and current status, a source such as native connectivity, API response, or probe, and elapsed time where useful. Preserve the distinction between unavailable network, unreachable server, and an inconclusive check. Respect the service's debounce, stale-result checks, and recovery semantics. Avoid additional network requests, subscriptions, or status emissions solely for diagnostics.
- **Related app events.** Reuse the logger for requested startup, session, and handled failure diagnostics. Use stable event names such as `app.started` and `session.changed`, a severity level, and a small map of structured fields. Attach a session state or outcome in place of identity data. Keep logger failures isolated from app behavior.

Use allowlisted fields. Remove credentials, authorization and cookie values, signed URLs, query values, PINs, notification tokens and payloads, and personal data. Error messages, response bodies, and encoded bytes can carry the same data. Use method, path templates, lengths, status codes, and typed failure names as defaults. Keep diagnostic output local to the console.

## Example for a Flutter app with two flavors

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

## Verify both flavors

| Flutter mode | Flag disabled or missing | Flag enabled |
| --- | --- | --- |
| Debug | Silent | Logs emitted |
| Profile | Silent | Silent |
| Release | Silent | Silent |

- Check this matrix for staging and production. Exercise each flavor's normal launch with its matching config. If a legacy debug-only setting still exists, verify that profile and release stay silent with the primary flag enabled and the legacy setting disabled. Where a mode cannot be run, describe which checks ran and which still need runtime verification.
- Check the gate with a recording sink injected through the gated factory and verify interceptor registration. Use local fixtures or injected dependencies to exercise request correlation, foreground and background notification gating, and accepted connectivity transitions. Verify that output omits sensitive fields and that disabling logs leaves each operation and its result unchanged.
