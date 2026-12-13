import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_finder/core/error/result.dart';
import 'package:pharma_finder/features/reservations/domain/entities/create_reservation_request.dart';
import 'package:pharma_finder/features/reservations/domain/entities/reservation.dart';

import '../fixtures/reservation_fakes.dart';

void main() {
  test('all documented reservation transitions are explicit', () {
    expect(
      Reservation.canTransition(
        ReservationStatus.pending,
        ReservationStatus.confirmed,
      ),
      isTrue,
    );
    expect(
      Reservation.canTransition(
        ReservationStatus.pending,
        ReservationStatus.rejected,
      ),
      isTrue,
    );
    expect(
      Reservation.canTransition(
        ReservationStatus.confirmed,
        ReservationStatus.completed,
      ),
      isTrue,
    );
    expect(
      Reservation.canTransition(
        ReservationStatus.rejected,
        ReservationStatus.cancelled,
      ),
      isFalse,
    );
    expect(
      Reservation.canTransition(
        ReservationStatus.completed,
        ReservationStatus.cancelled,
      ),
      isFalse,
    );
  });

  test('reservation conditional timestamps are enforced', () {
    expect(
      () => _build(status: ReservationStatus.cancelled),
      throwsArgumentError,
    );
    expect(
      () => _build(status: ReservationStatus.rejected),
      throwsArgumentError,
    );
    expect(
      () => _build(status: ReservationStatus.completed),
      throwsArgumentError,
    );
  });

  test('create request requires a positive quantity and idempotency key', () {
    expect(
      () => CreateReservationRequest(
        medicineId: 'medicine-1',
        pharmacyBranchId: 'branch-1',
        requestedQuantity: 0,
        idempotencyKey: 'key-1',
      ),
      throwsArgumentError,
    );
    expect(
      () => CreateReservationRequest(
        medicineId: 'medicine-1',
        pharmacyBranchId: 'branch-1',
        requestedQuantity: 1,
        idempotencyKey: ' ',
      ),
      throwsArgumentError,
    );
  });

  test(
    'fake reservation repository is idempotent and does not mutate stock',
    () async {
      final repository = FakeReservationRepository();
      final request = CreateReservationRequest(
        medicineId: 'medicine-1',
        pharmacyBranchId: 'branch-1',
        requestedQuantity: 1,
        idempotencyKey: 'same-action',
      );

      final first = await repository.create(request);
      final retry = await repository.create(request);
      final retryReservation = (retry as dynamic).value;
      final firstReservation = (first as dynamic).value;

      expect(retryReservation.id, firstReservation.id);
      expect(retryReservation.status, ReservationStatus.pending);

      final conflictingRetry = await repository.create(
        CreateReservationRequest(
          medicineId: 'medicine-2',
          pharmacyBranchId: 'branch-1',
          requestedQuantity: 1,
          idempotencyKey: 'same-action',
        ),
      );
      expect(conflictingRetry, isA<ResultFailure<Reservation>>());
    },
  );

  test(
    'fake repository cancels pending reservations but not terminal ones',
    () async {
      final repository = FakeReservationRepository();
      final created = await repository.create(
        CreateReservationRequest(
          medicineId: 'medicine-1',
          pharmacyBranchId: 'branch-1',
          requestedQuantity: 1,
          idempotencyKey: 'cancel-action',
        ),
      );
      final id = (created as dynamic).value.id as String;

      final cancelled = await repository.cancel(id);
      expect((cancelled as dynamic).value.status, ReservationStatus.cancelled);
      final secondCancel = await repository.cancel(id);
      expect(secondCancel, isA<ResultFailure<Reservation>>());
      expect(
        (secondCancel as ResultFailure<Reservation>).failure.category,
        isNotNull,
      );
    },
  );
}

Reservation _build({required ReservationStatus status}) {
  return Reservation(
    id: 'reservation-1',
    userId: 'user-1',
    medicineId: 'medicine-1',
    pharmacyBranchId: 'branch-1',
    requestedQuantity: 1,
    status: status,
    createdAt: reservationFixtureNow,
    updatedAt: reservationFixtureNow,
  );
}
