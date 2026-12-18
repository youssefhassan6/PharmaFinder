# Medicine search feature

Feature-owned implementation of the medicine catalog search described in
`docs/INTEGRATION_CONTRACTS.md`.

## What is included

- **Data**: deterministic in-memory demo catalog, a feature-local data source,
  a `MedicineModel` translation type, and `MedicineRepositoryImpl`.
- **Domain**: `SearchMedicines` and `GetMedicineById` use cases over the
  existing `MedicineRepository` contract.
- **Presentation**: `MedicineSearchCubit` and `MedicineDetailCubit` with
  immutable states, a responsive search page, a read-only medicine detail page,
  and shared medicine widgets.
- **DI**: `registerMedicineSearchFeature(GetIt)`, intentionally called by the
  composition root rather than modifying shared injection code.

The feature imports only `core/`, `shared/`, and its own layers. It does not
import another feature, call a backend, or add dependencies.

## Compose the feature

### 1. Register dependencies

From the composition root, after the app-wide registrations:

```dart
import 'features/medicine_search/medicine_search_di.dart';

await configureDependencies();
registerMedicineSearchFeature(getIt);
```

Registration is idempotent and registers:

- `MedicineLocalDataSource` → `InMemoryMedicineLocalDataSource`
- `MedicineRepository` → `MedicineRepositoryImpl`
- `SearchMedicines`, `GetMedicineById`
- `MedicineSearchCubit` (factory)
- `MedicineDetailCubit` (factory)

To use a different approved local source, register your
`MedicineLocalDataSource` before calling `registerMedicineSearchFeature`.

### 2. Register the search route

The route table is maintainer-owned. Add the search route where `/medicines`
is composed:

```dart
GoRoute(
  path: '/medicines',
  name: 'medicines',
  builder: (context, state) {
    return BlocProvider<MedicineSearchCubit>(
      create: (_) => getIt<MedicineSearchCubit>(),
      child: MedicineSearchPage(
        initialQuery: state.uri.queryParameters['query'],
        onMedicineSelected: (medicine) {
          context.push('/medicines/${Uri.encodeComponent(medicine.id)}');
        },
      ),
    );
  },
),
```

`MedicineSearchPage` expects a `MedicineSearchCubit` above it. Its optional
`onMedicineSelected` callback prevents this feature from importing router
state; the route owner decides how selection becomes navigation.

### 3. Register the detail route

Add the detail child route next to the search route:

```dart
GoRoute(
  path: '/medicines/:medicineId',
  name: 'medicine-details',
  builder: (context, state) {
    return BlocProvider<MedicineDetailCubit>(
      create: (_) => getIt<MedicineDetailCubit>(),
      child: MedicineDetailPage(
        medicineId: state.pathParameters['medicineId']!,
        onBackToSearch: () => context.pop(),
      ),
    );
  },
),
```

`MedicineDetailPage` expects a `MedicineDetailCubit` above it and loads the
medicine on mount. It renders loading, loaded, and error states. `notFound`
errors hide retry and keep the back action. `onBackToSearch` is optional; when
omitted, the page uses the navigator fallback if the route can pop.

The detail screen shows only catalog fields: display name, generic and brand
names, strength, dosage form, description, and prescription classification. It
shows no pharmacy availability, reservation action, diagnosis, or treatment
recommendation.

### 4. Reuse the use cases directly

Both use cases are available from the container:

`GetMedicineById` trims the opaque ID, rejects blank IDs with a validation
failure, and delegates to `MedicineRepository.getById` for `notFound` handling.

## Screen behavior

### Search

- Initial search browses the full demo catalog.
- Typing triggers a 350 ms debounced search.
- Submitting the field searches immediately.
- Loading, success, empty, and error states are rendered independently.
- The next page loads automatically near the end of the list and through an
  explicit **Load more** button.
- Load-more failures keep existing results visible and offer retry.
- Stale search responses are ignored, so an older request cannot overwrite a
  newer query.
- Layout is centered and width-constrained, with adaptive padding for compact
  and wide screens.

### Detail

- Loads `GetMedicineById` on mount and on ID change.
- Loading, loaded, and error states are rendered independently.
- Stale detail responses are ignored, so an older request cannot overwrite a
  newer one.
- Retry is offered for network and service failures, not for `notFound`,
  `validation`, or authorization failures.
- Back navigation uses the supplied `onBackToSearch` hook, falling back to the
  navigator when the route can pop.
- The same responsive width constraint and adaptive padding are used.

Stable widget keys for integration tests:

| Key | Meaning |
| --- | --- |
| `medicine-search-field` | Search text field |
| `medicine-search-clear` | Header clear action |
| `medicine-search-loading` | Loading state |
| `medicine-search-results` | Result list |
| `medicine-search-card-<medicineId>` | One medicine card |
| `medicine-search-empty` | Empty state |
| `medicine-search-error` | Error state |
| `medicine-search-retry` | Error retry |
| `medicine-search-load-more` | Explicit next-page action |
| `medicine-detail-loading` | Detail loading state |
| `medicine-detail-content` | Loaded detail body |
| `medicine-detail-title` | Medicine display name |
| `medicine-detail-description` | Catalog description section |
| `medicine-detail-prescription-badge` | Prescription badge |
| `medicine-detail-prescription-notice` | Prescription classification notice |
| `medicine-detail-error` | Detail error state |
| `medicine-detail-retry` | Detail error retry |
| `medicine-detail-back` | Error-state back action |
| `medicine-detail-appbar-back` | App bar back action |

## Assumptions and unresolved requirements

- The demo catalog is deterministic and not authoritative inventory.
- Search matches `displayName`, `genericName`, and `brandName` using
  case-insensitive substring matching. Fuzzy matching, accent folding, and
  ranking are not part of the current contract.
- Result ordering is display name then catalog position for deterministic demo
  output. IDs are never sorted or parsed. A backend implementation may apply
  its own stable ordering.
- Pagination cursors are repository-owned and opaque. A malformed or
  out-of-range cursor maps to a `validation` failure.
- The default page size is 20. No maximum is enforced because no product page-
  size policy is defined.
- No `/medicines/:medicineId` route is registered here; the composition root
  owns both route entries. The detail page and `MedicineDetailCubit` are fully
  implemented and only need the route wiring shown above.
- The detail screen renders catalog data only. It does not provide medical
  advice, diagnoses, treatment recommendations, or alternative medicines.
- Availability, pharmacy inventory, and reservations are out of scope.
- The page starts a browse-all search on mount. A future product decision to
  require a non-empty first query would change that behavior.
