---
name: flutter-bloc-clean-architecture
description: Structure, implement, refactor, and review new or existing Flutter apps using feature-first Clean Architecture and event-driven Bloc. Use for Flutter project scaffolding, feature layout, state management, dependency boundaries, or an incremental architecture migration.
---

# Flutter BLoC and Clean Architecture

Read the target repository's `AGENTS.md`, architecture documentation, and relevant entry points first. Apply explicit project conventions for paths, tooling, dependencies, and validation. Use the [complete project structure](references/project-structure.md) when scaffolding an app, adding a feature that needs several layers, or mapping an existing layout.

## Organize and wire each feature

- Group product code under `lib/features/<feature>/`. Keep route-level pages, widgets, and BLoCs in `presentation/`. Put immutable application values, repository and capability contracts, and reusable business rules in plain Dart `domain/`. Put concrete repositories, serialized models, mappers, and external adapters in `data/`.
- Let presentation and data depend on domain. Inject domain contracts into BLoCs. Keep Flutter, HTTP, Firebase, plugin, and storage types outside domain. Translate transport failures and models at the data boundary using the project's existing failure and result conventions.
- Call an injected repository directly for a straightforward operation. Add a domain use case when it owns a business rule, coordinates capabilities, or serves multiple callers. Create subdirectories as their responsibilities emerge.
- Wire implementations and dependency lifetimes in the bootstrap, `app/di/`, and owning provider scopes. Keep service lookup out of BLoCs. Put shared infrastructure and UI primitives in `core/`. Keep dependencies between features explicit through public domain contracts or app-level composition.

## Use event-driven BLoC

- Model business and shared application state with `Bloc<Event, State>`. Use named events registered through `on<Event>` and immutable state snapshots. Organize each BLoC under `presentation/bloc/` in separate `*_bloc.dart`, `*_event.dart`, and `*_state.dart` files. Apply the same pattern where the project owns app-wide state such as authentication, locale, theme, or connectivity.
- Dispatch events from widgets and external callbacks. Use `BlocBuilder` or `BlocSelector` for rendering and `BlocListener` for one-time effects such as navigation or messages. Keep focus, text selection, scrolling, and animation with the owning widget.
- Emit from active handlers and keep asynchronous work within their lifecycle. Choose ordering and completion rules across related event types. Reject obsolete responses after a change of request or session when relevant. Cancel owned subscriptions, timers, and cancellable requests when their owner closes. Keep previously emitted collections immutable.
- When a newer request or session supersedes in-flight work, guard local and shared cache writes at their owner as well as state emissions in the BLoC. Scope cached data by request or account where the data requires isolation.
- Match provider lifetimes to the state lifetime. `BlocProvider(create: ...)` owns its instance and closes it. `BlocProvider.value` shares an existing instance whose owner still closes it.

## Apply to new and existing projects

- For a new app, start with the feature-first layout and wire one working route through widget, BLoC, injected domain contract, and data implementation. Add infrastructure and tests for the responsibilities that the app actually uses. Record project-specific conventions in `AGENTS.md` or the architecture guide.
- For an existing app, trace the current route, state owner, contracts, adapters, and tests before editing. Follow established folder names and update the feature in scope. For an approved migration, move one coherent slice at a time and update imports, providers, routes, generated wiring, previews, and tests that use it. Preserve existing behavior, public contracts, and user changes through each slice.
- When converting a ViewModel, ChangeNotifier, or Cubit, move business commands into named event handlers and have the view render immutable BLoC state. Keep existing widget lifecycle resources with their owners.
- Run formatting for changed Dart files, the repository's analyzer, and focused tests for the paths changed. Check release flavors or platform-specific startup when the work changes their configuration. Keep test fakes and fixtures separate from production wiring.
