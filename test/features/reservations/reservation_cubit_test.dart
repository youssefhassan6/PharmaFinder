import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_finder/core/error/failure.dart';
import 'package:pharma_finder/core/error/result.dart';
import 'package:pharma_finder/features/reservations/data/datasources/mock_reservation_data_source.dart';
import 'package:pharma_finder/features/reservations/data/repositories/mock_reservation_repository.dart';
import 'package:pharma_finder/features/reservations/domain/entities/reservation.dart';
import 'package:pharma_finder/features/reservations/domain/entities/create_reservation_request.dart';
import 'package:pharma_finder/features/reservations/domain/repositories/reservation_repository.dart';
import 'package:pharma_finder/features/reservations/domain/entities/reservation_filter.dart';
import 'package:pharma_finder/features/reservations/domain/usecases/cancel_reservation.dart';
import 'package:pharma_finder/features/reservations/domain/usecases/create_reservation.dart';
import 'package:pharma_finder/features/reservations/domain/usecases/list_my_reservations.dart';
import 'package:pharma_finder/features/reservations/presentation/cubit/reservation_create_cubit.dart';
import 'package:pharma_finder/features/reservations/presentation/cubit/reservation_list_cubit.dart';
import 'package:pharma_finder/shared/models/async_state.dart';

void main() {
  test('reservation list cubit emits loading then success', () async {
    final repository = MockReservationRepository();
    final cubit = ReservationListCubit(
      listReservations: ListMyReservations(repository),
      cancelReservation: CancelReservation(repository),
    );

    expect(
      cubit.stream,
      emitsInOrder(<Matcher>[
        predicate<ReservationListState>(
          (state) => state.content is AsyncLoading<Page<Reservation>>,
        ),
        predicate<ReservationListState>(
          (state) => state.content is AsyncSuccess<Page<Reservation>>,
        ),
      ]),
    );
    await cubit.load();
    await cubit.close();
  });

  test('reservation list cubit preserves empty success state', () async {
    final repository = MockReservationRepository(
      dataSource: MockReservationDataSource(reservations: const []),
    );
    final cubit = ReservationListCubit(
      listReservations: ListMyReservations(repository),
      cancelReservation: CancelReservation(repository),
    );

    await cubit.load();

    final content = cubit.state.content;
    expect(content, isA<AsyncSuccess<Page<Reservation>>>());
    expect((content as AsyncSuccess<Page<Reservation>>).data.items, isEmpty);
    await cubit.close();
  });

  test('reservation list cubit exposes typed errors', () async {
    final repository = MockReservationRepository(
      dataSource: MockReservationDataSource(
        listFailure: const Failure(
          'Unable to load reservations.',
          category: FailureCategory.network,
        ),
      ),
    );
    final cubit = ReservationListCubit(
      listReservations: ListMyReservations(repository),
      cancelReservation: CancelReservation(repository),
    );

    await cubit.load();

    expect(cubit.state.content, isA<AsyncFailure<Page<Reservation>>>());
    expect(
      (cubit.state.content as AsyncFailure<Page<Reservation>>).failure.category,
      FailureCategory.network,
    );
    await cubit.close();
  });

  test(
    'create cubit preserves a key for retries and changes it for new input',
    () async {
      final repository = _RecordingReservationRepository();
      final cubit = ReservationCreateCubit(CreateReservation(repository));

      await cubit.submitFields(
        medicineId: 'medicine-1',
        pharmacyBranchId: 'branch-1',
        requestedQuantity: 1,
      );
      await cubit.retry();
      await cubit.submitFields(
        medicineId: 'medicine-1',
        pharmacyBranchId: 'branch-1',
        requestedQuantity: 2,
      );

      expect(repository.requests, hasLength(3));
      expect(
        repository.requests[1].idempotencyKey,
        repository.requests[0].idempotencyKey,
      );
      expect(
        repository.requests[2].idempotencyKey,
        isNot(repository.requests[0].idempotencyKey),
      );
      await cubit.close();
    },
  );
}

final class _RecordingReservationRepository implements ReservationRepository {
  final List<CreateReservationRequest> requests = <CreateReservationRequest>[];

  @override
  Future<Result<Reservation>> create(CreateReservationRequest request) async {
    requests.add(request);
    final now = DateTime.utc(2026, 1, 1, 12);
    return ResultSuccess(
      Reservation(
        id: 'reservation-created',
        userId: 'user-1',
        medicineId: request.medicineId,
        pharmacyBranchId: request.pharmacyBranchId,
        requestedQuantity: request.requestedQuantity,
        status: ReservationStatus.pending,
        createdAt: now,
        updatedAt: now,
      ),
    );
  }

  @override
  Future<Result<Reservation>> getById(String reservationId) {
    throw UnimplementedError();
  }

  @override
  Future<Result<Page<Reservation>>> listMine(ReservationFilter? filter) {
    throw UnimplementedError();
  }

  @override
  Future<Result<Reservation>> cancel(String reservationId) {
    throw UnimplementedError();
  }
}
