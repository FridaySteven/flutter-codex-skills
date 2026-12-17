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

See the [two-flavor example](references/two-flavor-example.md) when wiring the logger, Dio interceptor, background messages or connectivity diagnostics. Adapt the sample flags and commands to the project's launcher and environments.

## Verify affected flavors

| Flutter mode | Flag disabled or missing | Flag enabled |
| --- | --- | --- |
| Debug | Silent | Logs emitted |
| Profile | Silent | Silent |
| Release | Silent | Silent |

- Check this matrix for staging and production where configured. Exercise each flavor's normal launch with its matching config. If a legacy debug-only setting still exists, verify that profile and release stay silent with the primary flag enabled and the legacy setting disabled. Where a mode cannot be run, describe which checks ran and which still need runtime verification.
- Check the gate with a recording sink injected through the gated factory and verify interceptor registration. Use local fixtures or injected dependencies to exercise request correlation, foreground and background notification gating, and accepted connectivity transitions. Verify that output omits sensitive fields and that disabling logs leaves each operation and its result unchanged.
