import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_finder/core/error/failure.dart';
import 'package:pharma_finder/core/error/result.dart';
import 'package:pharma_finder/features/reservations/data/datasources/mock_reservation_data_source.dart';
import 'package:pharma_finder/features/reservations/data/models/reservation_model.dart';
import 'package:pharma_finder/features/reservations/data/repositories/mock_reservation_repository.dart';
import 'package:pharma_finder/features/reservations/domain/entities/create_reservation_request.dart';
import 'package:pharma_finder/features/reservations/domain/entities/reservation.dart';

void main() {
  test(
    'mock repository maps models and supports deterministic idempotent create',
    () async {
      final repository = MockReservationRepository();
      final request = CreateReservationRequest(
        medicineId: 'medicine-1',
        pharmacyBranchId: 'branch-1',
        requestedQuantity: 1,
        idempotencyKey: 'action-1',
      );

      final first = await repository.create(request);
      final retry = await repository.create(request);

      expect(first, isA<ResultSuccess<Reservation>>());
      expect(retry, isA<ResultSuccess<Reservation>>());
      expect(
        (retry as ResultSuccess<Reservation>).value.id,
        (first as ResultSuccess<Reservation>).value.id,
      );
      expect((first).value.status, ReservationStatus.pending);
    },
  );

  test(
    'reusing an idempotency key with another payload is a conflict',
    () async {
      final repository = MockReservationRepository();
      final firstRequest = CreateReservationRequest(
        medicineId: 'medicine-1',
        pharmacyBranchId: 'branch-1',
        requestedQuantity: 1,
        idempotencyKey: 'action-1',
      );
      await repository.create(firstRequest);

      final result = await repository.create(
        CreateReservationRequest(
          medicineId: 'medicine-2',
          pharmacyBranchId: 'branch-1',
          requestedQuantity: 1,
          idempotencyKey: 'action-1',
        ),
      );

      expect(result, isA<ResultFailure<Reservation>>());
      expect(
        (result as ResultFailure<Reservation>).failure.category,
        FailureCategory.conflict,
      );
    },
  );

  test('mock data source distinguishes empty results from failures', () async {
    final emptyRepository = MockReservationRepository(
      dataSource: MockReservationDataSource(
        reservations: const <ReservationModel>[],
      ),
    );
    final empty = await emptyRepository.listMine(null);
    expect((empty as ResultSuccess<Page<Reservation>>).value.items, isEmpty);

    final failedRepository = MockReservationRepository(
      dataSource: MockReservationDataSource(
        listFailure: const Failure(
          'Reservations are temporarily unavailable.',
          category: FailureCategory.serviceUnavailable,
        ),
      ),
    );
    final failure = await failedRepository.listMine(null);
    expect(failure, isA<ResultFailure<Page<Reservation>>>());
  });

  test('cancel updates only cancellable reservations', () async {
    final repository = MockReservationRepository();
    final cancelled = await repository.cancel('reservation-pending');
    expect(
      (cancelled as ResultSuccess<Reservation>).value.status,
      ReservationStatus.cancelled,
    );

    final terminal = await repository.cancel('reservation-completed');
    expect(terminal, isA<ResultFailure<Reservation>>());
    expect(
      (terminal as ResultFailure<Reservation>).failure.category,
      FailureCategory.conflict,
    );
  });
}
