# Sessions and request behavior

## Bearer tokens and refresh

- Use an app-owned session service to restore secure credentials at startup, apply the token set returned by sign-in, and clear it on sign-out. Persist a rotating access/refresh pair together. Serialize persistence mutations and invalidate the in-memory session synchronously on sign-out or account switch. Protect account-scoped state and caches from concurrent session changes.
- Match request scheme, host and effective port before injecting the bearer. Keep tokens out of query parameters and shared default headers. Use a Retrofit `@Extra` marker for anonymous endpoints on the same API. A third-party or public client should have no app auth, refresh, cookies, or API health reporting. Disable automatic credentialed redirects on adapters that support it. Browser redirects are governed by browser policy and server behavior, so check the target browser and design credentialed endpoints without redirects.
- Refresh only on the backend's expiry signal. The example uses a trusted, protected request's 401. The refresh client has no auth interceptor or refresh recursion. Share one refresh attempt among concurrent failures of the same session. If a late 401 used an older access token for the current session, use the already-rotated token. Exclude sign-in, refresh, and other anonymous calls from session-expiry decisions.
- Replay a safe, still-current request at most once with its original query, options and cancellation token. Recheck session ownership after asynchronous work. Clear credentials only for a terminal rejection defined by the backend and owned by the same session. A network failure or server outage during refresh generally requires a retry later. When the backend has no refresh endpoint, expire the current session on its documented terminal signal and hand sign-in navigation to the app's session owner.
- The example replays GET and HEAD only. For writes, reconcile the original result using the API contract before resubmitting. Wire session change notifications and cancellation of all account-scoped work in the app that owns the active session.

## Cancellation, caches, and recovery

- Expose a transport-neutral cancellation handle if a domain interface needs cancellation. Bridge it to a per-operation Dio `CancelToken` and pass it to Retrofit with `@CancelRequest()`. Release the bridge when work completes. If multiple requests intentionally form one operation, sharing a token cancels the entire group.
- Cancel an active search, load, or pagination operation when its owner closes or when a newer operation supersedes it. Guard both the BLoC emission and repository side effects. Check immediately before any cache commit and use an ownership-aware commit if the write itself awaits. Key caches by the inputs that affect results, such as account, locale, filters, and cursor. Cancellation should preserve appropriate existing data and bypass ordinary error toasts.
- Treat OS network status as a hint. A network interface does not guarantee API reachability. If the app needs a health probe, give it a bounded timeout and its own credential-free client. Revalidate once after recovery at the appropriate lifecycle boundary. Coalesce with in-flight reads and check the current session before applying results.

## Diagnostics and verification

Use an allowlist of metadata such as HTTP method, known endpoint label, status, duration, and a safe correlation ID. Keep raw exception strings, full URLs, request headers, auth tokens, cookies, and bodies out of logs unless a specific safe field has been approved. Leave TLS verification enabled.

Use test adapters to exercise the generated request shape and credential routing. Cover one refresh for simultaneous 401s, a refresh rejection, transient refresh failures, cancellation while waiting to replay, and late results after sign-out or account switch. Test that a canceled operation cannot update shared caches when the target feature uses them.
