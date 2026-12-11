# iBelanja logging reference

Use these checkout-relative paths when iBelanja is available. Follow the target app's existing clients and feature ownership when the layout differs.

| Area | iBelanja source | Pattern to reuse |
| --- | --- | --- |
| Config and bootstrap | `config/staging.json`, `config/production.json`, `lib/core/config/app_config.dart`, `lib/main.dart`, `lib/app/di/app_dependencies.dart` | Load a typed configuration from the flavor's Dart defines and share one logger through startup and dependency injection. |
| Console sink | `lib/core/logging/app_logger.dart` | Use structured event names, levels, and fields. Isolate sink failures. The console output splits long lines on Unicode boundaries for mobile log limits. |
| HTTP | `lib/core/network/app_network_services.dart`, `lib/core/network/dio_factory.dart`, `lib/core/network/app_network_log_interceptor.dart` | Register on intended API and public clients. Correlate request, response, and errors with request-local metadata and elapsed time. The interceptor forwards the transaction and observes streamed bytes during consumption. |
| Notifications | `lib/features/notifications/data/firebase_notifications_gateway.dart`, `lib/features/notifications/presentation/bloc/notifications_bloc.dart` | Trace permission, token lifecycle, receipt, opening, and failures. The top-level Firebase background callback creates its own configured logger. |
| Internet | `lib/core/connectivity/internet_connection_service.dart`, `lib/core/connectivity/bloc/internet_bloc.dart`, `lib/core/network/internet_guard_interceptor.dart`, `lib/core/network/reachability_api_probe.dart` | Add diagnostics at accepted connectivity transitions and probe outcomes. The service owns check versions and debounce, while the BLoC owns recovery ticks. The API guard reports reachability from the API origin. |
| App events | `lib/main.dart`, `lib/app/app_foundation.dart` | Report startup and session events through the shared logger. |
| Tests | `test/core/logging/app_logger_test.dart`, `test/core/network/app_network_services_test.dart` | Capture logs and cover client wiring and streaming. Add coverage for strict mode gating and sanitized fields where missing. |

The reference checkout uses `ENABLE_NETWORK_LOGGING` for shared diagnostics. Its staging config enables the flag and its production config disables it. Both set `NETWORK_LOGGING_DEBUG_ONLY` to `true`. The legacy `allowsLogging()` implementation can admit profile logs when that second flag is `false`. Apply the strict `kDebugMode && flag` gate from the skill and explicitly enable the primary flag in production config when production debug logs are requested.

The reference checkout logs complete HTTP data and Firebase message maps. Use the skill's allowlisted fields when implementing shared diagnostics. The connectivity service is the instrumentation point for internet events and does not currently have dedicated log calls.
