# PharmaFinder Architecture

## Goals

PharmaFinder uses a feature-first Clean Architecture. Each feature owns its
data access, domain rules, and UI state so that several developers can work in
parallel with minimal coupling.

## Layers

- `data/` contains DTOs/models, data sources, and repository implementations.
- `domain/` contains framework-independent entities, repository contracts, and
  use cases. It must not depend on Flutter or a concrete backend.
- `presentation/` contains pages, widgets, and Cubits. Cubits call use cases
  and expose `AsyncState<T>` or a feature-specific equivalent.
- `core/` contains app-wide infrastructure only: errors, routing, theme,
  utilities, and dependency registration. It must not contain feature business
  rules.
- `shared/` contains deliberately reusable widgets and models. A shared item
  must be generic enough to serve more than one feature.

## Dependency direction

`presentation -> domain <- data`

The domain layer owns repository interfaces. Data implements those interfaces,
and dependency injection supplies the implementation to presentation/use cases.
The UI must not call a data source or backend client directly.

## State convention

Use `AsyncState<T>` for ordinary async workflows:

1. `AsyncInitial` before work starts.
2. `AsyncLoading` while a use case is running.
3. `AsyncSuccess<T>` with the result.
4. `AsyncFailure<T>` with a domain-friendly `Failure`.

Features may extend this convention with feature-specific state when a screen
needs more than one independent async operation. Keep error mapping at the
repository/use-case boundary and keep user-facing copy out of data sources.

## Dependency injection and navigation

`core/di/injection.dart` composes app-wide infrastructure with GetIt. Each
feature should expose a small registration function for its own repositories,
data sources, and use cases; the composition root decides when to register it.

GoRouter is created in `core/routing/app_router.dart`. Route paths and names
are shared contracts. Feature route builders should receive typed route data
and should not read raw backend identifiers from unrelated features.

## Rules for parallel development

- A feature owns all files below its own `lib/features/<feature>/` directory.
- Do not import one feature's data, presentation, or private implementation
  into another feature.
- Communicate across features through domain contracts, shared models, and
  named navigation parameters documented in `INTEGRATION_CONTRACTS.md`.
- Prefer repository interfaces plus fake implementations in tests. Do not
  require a live backend for unit or widget tests.
- Changes to `lib/core/`, `lib/shared/`, route contracts, and dependency
  registration affect all developers and should be reviewed as shared changes.
- Do not place authentication, search, pharmacy, or reservation business logic
  in `core/` or `shared/`.

## Testing baseline

Every feature should add tests for its use cases/repositories and at least one
presentation behavior. Foundation tests cover routing, Material 3 theme setup,
the placeholder shell, and the shared async state convention.
