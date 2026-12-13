# Reservations feature

This feature owns the customer reservation list, details, creation, and
cancellation workflows. Its public entry point is `reservations.dart`.

## Demo wiring

At the composition root, create one repository and pass its use cases to the
pages:

```dart
final repository = MockReservationRepository();
final list = ListMyReservations(repository);
final create = CreateReservation(repository);
final get = GetReservation(repository);
final cancel = CancelReservation(repository);
```

Use `ReservationsPage` for `/reservations`,
`ReservationDetailPage(reservationId: id, getReservation: get)` for a detail
route, and `ReservationCreatePage(medicineId: ..., pharmacyBranchId: ...,`
`createReservation: create)` for `/reservations/new`.

The host composition root is responsible for registering the repository and
use cases, enforcing authentication at protected routes, and connecting the
documented route parameters. No reservation page reads another feature's
Cubit or data layer.

For a real adapter, implement `ReservationDataSource`, map its DTOs to
`ReservationModel`, and construct `MockReservationRepository`'s equivalent
repository adapter. Preserve the domain `ReservationRepository` contract and
return typed `Failure` values; do not pass backend exceptions to the UI.

The mock source is deterministic and in-memory. It returns successful creates
as `pending`, supports idempotent retries, and exposes injectable failures for
tests/demo scenarios.
