# Client setup and example

## Dependencies and generation

Use the Flutter and Dart SDK selected by the target project. For a fresh project, resolve compatible runtime and generator versions together. The sample uses Dio 5, Retrofit 4, and JSON serialization.

```sh
flutter pub add dio retrofit json_annotation
flutter pub add --dev build_runner retrofit_generator json_serializable
dart run build_runner build
```

Add `flutter_secure_storage` for an installed app that persists bearer credentials. Check its platform requirements against the selected version. Add `flutter_bloc` when the project uses BLoC. Use `fvm flutter` and `fvm dart` for an FVM-managed project. Follow the project's policy for checked-in generated files.

### Environments and clients

Inject configuration at startup. For example, pass `--dart-define-from-file=config/staging.json` with the matching staging flavor where applicable. A placeholder config for a new project is:

```json
{"API_BASE_URL":"https://staging.example.test"}
```

Build values can be read from the app binary. Put only public configuration in them. Keep the protocol and authority stable within a service, including the port. Reject credentials, query strings, and fragments in a base URL. Decide whether the base URL or the Retrofit route owns the API prefix and assert the final URI in a test. Let Dio encode query parameters. Keep separate Dio instances for third-party URLs and token refresh. On Flutter web, verify CORS and credential behavior with the actual browser adapter.

- Set bounded connect, send, and receive timeouts. Add per-call options for long uploads, downloads, or other special operations. A hard deadline must also cancel the underlying request.
- Install request policy for locale, auth and optional tracing before diagnostics. Use the locale header and request ID format in the API contract. Avoid global JSON `Content-Type` so Dio can set boundaries for `FormData` and use the server's required encodings.
- Keep HTTP status behavior explicit. Distinguish 401 from 403, preserve 429 and other status codes, and map 400/422 validation fields per contract. Test non-JSON errors, `204 No Content`, and any API whose success envelope carries application errors independently of HTTP status.
- Retry only when the operation is safe to repeat. If the contract permits retries, cap attempts, honor `Retry-After` when applicable, use backoff with jitter for transient failures, and keep one cancellation owner. A mutation needs an explicit server guarantee such as an idempotency key and a replayable body. Rebuild multipart bodies or streams before approved replay.

## Runnable example package

Copy the [example package](../assets/example/) into a temporary writable directory and run:

```sh
flutter pub get
dart run build_runner build
flutter analyze --no-pub
flutter test --no-pub
```

The tests run with an in-memory Dio adapter and example payloads. The package uses a fictitious notes API, with generated Retrofit and DTO files created by `build_runner`. Adapt the client configuration, refresh response shape, failure mapping, and feature endpoints to the target API. Keep sample data and test adapters out of production wiring.

At the app's composition root, initialize Flutter before restoring the secure session. Pass the same services to each feature and close them when their owning scope ends.

```dart
WidgetsFlutterBinding.ensureInitialized();
final config = NetworkConfig.fromDefines();
final services = NetworkServices(
  config: config,
  tokenStore: SecureTokenStore(apiBaseUri: config.apiBaseUri),
);
await services.session.restore();
```

The secure store is keyed by the validated API URL so builds with different service URLs can use the same local app identity. If environments share a URL but use separate tenants, include a stable tenant/environment identifier in that key or use separate native storage identities.

The `signIn` function calls the anonymous Retrofit endpoint and stores its credential pair through the session manager. The manager ignores sign-in results superseded by sign-out or a more recent attempt. Call `await services.session.signOut()` to clear the local session. Add server-side revocation when the contract calls for it.

Bind authenticated feature providers to the session generation so a user change or sign-out disposes the old BLoC and its data. A successful token refresh keeps the same generation. For example, use these widgets around the app's actual `NotesPage` and `SignInPage`:

```dart
ValueListenableBuilder<SessionStatus>(
  valueListenable: services.session.status,
  builder: (context, status, _) {
    if (!status.isSignedIn) return const SignInPage();
    return BlocProvider(
      key: ValueKey(status.generation),
      create: (_) => createNotesBloc(services)..add(const NotesRequested()),
      child: const NotesPage(),
    );
  },
)
```

| Example file | Responsibility |
| --- | --- |
| `lib/flutter_api_networking_example.dart` | Composition from network services to the notes repository and BLoC |
| `lib/src/network/network_services.dart` | Environment URL, Dio clients, locale header, sanitized diagnostics, and refresh transport |
| `lib/src/network/session.dart` | Secure token storage, session ownership, and Dio authentication |
| `lib/src/network/session_api.dart` | Anonymous Retrofit sign-in and credential DTOs |
| `lib/src/network/dio_api_failure.dart` | Transport-to-application failure translation |
| `lib/src/features/notes/` | Typed Retrofit methods, JSON DTOs, domain repository, cancellation, and BLoC |
| `test/` | Local transport and session tests |
