---
name: flutter-setup-api-networking
description: Build, extend or review Flutter REST endpoints using Retrofit over Dio with Freezed and json_serializable. Covers typed models, environment configuration, authentication, cancellation and repository integration.
---

# Set up Flutter API networking

## Scope

Use Retrofit over the configured Dio client for new REST endpoints. Define immutable request and response DTOs with Freezed and generate JSON mapping with `json_serializable`. For an existing app, preserve its DI, session ownership, interceptors and domain contracts. Migrate existing endpoints only when authorized, one tested slice at a time. A review or a bug fix alone does not authorize a stack migration.

## Start with the contract

- Read the target project's instructions, startup and DI, current networking, and SDK constraints. Reuse existing clients and failure conventions. For endpoint work, identify the API's method, path, request and response shapes, auth, pagination, error body, and retry guarantees from the supplied contract. Ask about unresolved contract details before implementing the affected behavior. Keep example routes and payloads out of product code.
- Choose the matching base URL for each app environment. Validate the URL at startup when an API is required. Use a long-lived Dio per service/trust boundary and inject it into Retrofit clients. Keep access and refresh tokens out of build configuration. Read [client setup](references/client-setup.md) for dependencies, generation, environment configuration, and the runnable example.
- Put shared configuration, interceptors, and transport mapping in `core/` or the existing infrastructure layer. Keep annotated Retrofit clients and JSON DTOs in feature data, and translate them into domain values and failures at the repository boundary. Inject domain repository contracts into BLoCs and construct implementations in bootstrap or DI. Verify one confirmed endpoint through the app’s dependency injection.

## Choose the behavior the API needs

- For authenticated calls, attach bearer credentials only to the configured HTTPS origin, mark anonymous endpoints explicitly, and use a credential-free client for unrelated hosts. Store session credentials through an injectable secure store. Add refresh only when supported by the backend. Read [sessions and request behavior](references/session-and-requests.md) for single-flight refresh, replay, session lifecycle, and cancellation.
- Map timeouts, connection failures, HTTP failures, malformed payloads, and cancellation where transport meets the application. Preserve structured field errors for validation. Configure status acceptance so the error pipeline still sees failures. Use connectivity to inform UI and recovery while allowing the real request to determine reachability.
- Tie each cancellable operation to its owner's lifecycle. Propagate cancellation to Dio and check request identity before publishing state or writing caches. Set specific policy for retry, pagination, uploads, and any backend-specific headers. Enable debug logging only when safe metadata can be captured without tokens, URLs with query values, payloads, or account identifiers.

## Verify the endpoint

- Run `build_runner` for Freezed, JSON mapping and Retrofit. Format changed source files and run the project analyzer and focused tests. Assert the outgoing route, query and JSON body, then check nested decoding, required fields and malformed payloads. Use injected adapters or fakes for success, error, cancellation, and auth cases. With refresh enabled, test concurrent 401s, token rotation, stale sessions, and replay limits. Verify applicable environments when startup wiring changes.
