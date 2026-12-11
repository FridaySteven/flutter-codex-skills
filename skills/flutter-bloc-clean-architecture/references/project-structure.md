# Flutter project structure

Group product code under `lib/features/<feature>/`. Give a feature its own domain, data, and presentation as those layers become necessary. Keep application startup and dependency assembly in `lib/app/`, shared infrastructure in `lib/core/`, and localized UI text in `lib/l10n/`.

## Example tree

Catalog loads products from a remote service and uses a local cache. This tree shows where its code and tests fit in a larger app. Create each file or directory when it has a concrete responsibility. The cache, use case, and integration test are examples of optional additions.

```text
.
├── AGENTS.md
├── assets/
│   └── images/
│       └── catalog_placeholder.png
├── integration_test/
│   └── catalog_flow_test.dart
├── lib/
│   ├── main.dart
│   ├── app/
│   │   ├── app.dart
│   │   ├── bootstrap.dart
│   │   ├── config/
│   │   │   └── app_config.dart
│   │   ├── di/
│   │   │   └── app_dependencies.dart
│   │   ├── router/
│   │   │   └── app_router.dart
│   │   └── theme/
│   │       ├── bloc/
│   │       │   ├── theme_bloc.dart
│   │       │   ├── theme_event.dart
│   │       │   └── theme_state.dart
│   │       └── app_theme.dart
│   ├── core/
│   │   ├── network/
│   │   │   └── api_client.dart
│   │   └── widgets/
│   │       └── retry_view.dart
│   ├── features/
│   │   └── catalog/
│   │       ├── domain/
│   │       │   ├── entities/
│   │       │   │   └── product.dart
│   │       │   ├── repositories/
│   │       │   │   └── catalog_repository.dart
│   │       │   └── use_cases/
│   │       │       └── load_available_products.dart
│   │       ├── data/
│   │       │   ├── data_sources/
│   │       │   │   ├── catalog_local_data_source.dart
│   │       │   │   └── catalog_remote_data_source.dart
│   │       │   ├── dto/
│   │       │   │   └── product_dto.dart
│   │       │   ├── mappers/
│   │       │   │   └── product_mapper.dart
│   │       │   └── repositories/
│   │       │       └── catalog_repository_impl.dart
│   │       └── presentation/
│   │           ├── bloc/
│   │           │   ├── catalog_bloc.dart
│   │           │   ├── catalog_event.dart
│   │           │   └── catalog_state.dart
│   │           ├── pages/
│   │           │   └── catalog_page.dart
│   │           └── widgets/
│   │               └── product_tile.dart
│   └── l10n/
│       └── app_en.arb
├── test/
│   ├── app/
│   │   └── router/
│   │       └── app_router_test.dart
│   ├── core/
│   │   └── network/
│   │       └── api_client_test.dart
│   ├── features/
│   │   └── catalog/
│   │       ├── domain/
│   │       │   └── use_cases/
│   │       │       └── load_available_products_test.dart
│   │       ├── data/
│   │       │   ├── mappers/
│   │       │   │   └── product_mapper_test.dart
│   │       │   └── repositories/
│   │       │       └── catalog_repository_impl_test.dart
│   │       └── presentation/
│   │           ├── bloc/
│   │           │   └── catalog_bloc_test.dart
│   │           └── pages/
│   │               └── catalog_page_test.dart
│   ├── fixtures/
│   │   └── catalog/
│   │       └── products.json
│   └── support/
│       └── fake_catalog_repository.dart
└── pubspec.yaml
```

## Responsibilities and dependencies

- **App.** Keep `main.dart` small. Bootstrap runtime configuration and services, assemble concrete data sources and repositories, and pass the dependencies into the app and route builders. Route builders can create feature-scoped BLoCs when opening pages. The app root configures routing, themes, and localizations. Startup can use plain constructor injection or the project's existing dependency injection mechanism.
- **Domain.** Define immutable entities and repository interfaces in plain Dart. Add a use case for distinct business behavior, such as determining which products the current storefront can sell or combining results across repositories. A BLoC can call an injected repository interface for an operation that already expresses the feature's need.
- **Data.** Read or write external data and implement the domain repository. Keep data-source details such as JSON, cache records, and transport exceptions inside this layer. Convert DTOs to domain entities at the boundary. Put small mappings beside their DTOs if dedicated mapper files would add indirection.
- **Presentation.** Build route-level pages, feature widgets, and event-driven BLoCs. Register handlers in `catalog_bloc.dart` and define named events and immutable states in `catalog_event.dart` and `catalog_state.dart`. Use widgets to dispatch events and render state. Keep focus, animation, and other widget-lifetime resources with their widgets. Inject a domain use case or repository into the BLoC.
- **Shared code and state.** Put reusable UI and infrastructure in `core/` when multiple features need the same behavior. Keep shared code independent of particular features. Own app-wide UI preferences such as theme mode under `app/` and provide them from the app root. Give session or authentication business state a feature owner even when the app root provides it for routing or other screens.
- **Assets, localization, and tests.** Declare shipped assets in `pubspec.yaml` and keep user-facing strings in the project's localization catalogs. Mirror production paths under `test/` for the behaviors covered. Store sample payloads in `test/fixtures/` and reusable test doubles in `test/support/` when needed. Use `integration_test/` for flows that need the assembled app or a device.

Domain code is independent of Flutter, BLoC, transport, and storage. Data and presentation both depend on domain. App assembly is the point that may import concrete feature dependencies from both layers. Keep a feature's widgets, data sources, and repository implementation private to that feature wherever possible. When routing or another feature needs access, expose a small entry point or domain contract.

## Minimal Catalog flow

1. `AppDependencies` constructs `CatalogRepositoryImpl` with a remote data source. Add a local data source when Catalog needs offline or cached reads.
2. The Catalog route creates `CatalogBloc` with the repository contract and dispatches `CatalogStarted` once at creation. If a domain use case owns product eligibility, the route injects `LoadAvailableProducts` with the repository already wired into the use case.
3. The BLoC registers the event handler, emits a loading state, and awaits the domain operation. The repository maps source data to `Product` and returns the result through its domain contract.
4. The BLoC emits a loaded state with products, an empty state, or a failure state. `CatalogPage` builds the corresponding UI and dispatches `CatalogRetried` when the user selects Retry.
5. Test BLoC transitions with a fake repository, repository mapping and cache behavior with controlled data sources, and page rendering with injected dependencies.

## Moving from a layer-first or hybrid tree

Use the feature-first tree for new projects. In an existing project, use its established structure for scoped changes and move files as part of an agreed migration. This mapping helps identify the target owner for each existing folder.

| Existing location | Feature-first destination |
| --- | --- |
| `lib/data/` | `lib/features/<feature>/data/` for feature adapters, DTOs, and repository implementations. Move shared infrastructure such as the HTTP client to `lib/core/`. |
| `lib/domain/` | `lib/features/<feature>/domain/` for feature entities, repository contracts, and use cases. |
| `lib/ui/features/<feature>/` | `lib/features/<feature>/presentation/` with route-level pages, widgets, and BLoC files. |
| `lib/ui/features/<feature>/view_models/` | `lib/features/<feature>/presentation/bloc/` when adopting event-driven BLoC. Move business commands to named events and handlers, keep local widget lifecycle state in widgets, and preserve loading, success, failure, and retry behavior. |
| Shell, theme, router, and startup files | `lib/app/`, with `lib/main.dart` as the entry point. |
| `lib/ui/core/` | `lib/core/widgets/` for shared components and `lib/app/theme/` for application theme setup. |

Migrate one feature at a time. Preserve its route, dependency wiring, and observable state transitions as files move. A small feature may need only a repository interface, an implementation, a BLoC, and a page. Add entities, use cases, adapters, and subdirectories where they express responsibilities the feature has today.
