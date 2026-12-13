import 'package:pharma_finder/core/error/failure.dart';
import 'package:pharma_finder/core/error/result.dart';
import 'package:pharma_finder/features/reservations/domain/entities/create_reservation_request.dart';
import 'package:pharma_finder/features/reservations/domain/entities/reservation.dart';
import 'package:pharma_finder/features/reservations/domain/entities/reservation_filter.dart';
import 'package:pharma_finder/features/reservations/domain/repositories/reservation_repository.dart';

final reservationFixtureNow = DateTime.utc(2026, 1, 1, 12);

List<Reservation> buildReservationFixtures() => <Reservation>[
  _reservation(ReservationStatus.pending, 'reservation-pending'),
  _reservation(
    ReservationStatus.confirmed,
    'reservation-confirmed',
    confirmedAt: reservationFixtureNow,
  ),
  _reservation(
    ReservationStatus.cancelled,
    'reservation-cancelled',
    cancelledAt: reservationFixtureNow,
  ),
  _reservation(
    ReservationStatus.rejected,
    'reservation-rejected',
    rejectedAt: reservationFixtureNow,
    rejectionReason: 'Branch policy declined the request.',
  ),
  _reservation(
    ReservationStatus.expired,
    'reservation-expired',
    expiresAt: reservationFixtureNow,
  ),
  _reservation(
    ReservationStatus.completed,
    'reservation-completed',
    completedAt: reservationFixtureNow,
  ),
];

class FakeReservationRepository implements ReservationRepository {
  FakeReservationRepository({
    String currentUserId = 'user-1',
    List<Reservation>? reservations,
    DateTime? now,
  }) : _currentUserId = currentUserId,
       now = now ?? reservationFixtureNow,
       _reservations = <String, Reservation>{
         for (final reservation in reservations ?? buildReservationFixtures())
           reservation.id: reservation,
       };

  final String _currentUserId;
  final DateTime now;
  final Map<String, Reservation> _reservations;
  final Map<String, String> _idempotencyPayloads = <String, String>{};
  final Map<String, String> _idempotencyReservationIds = <String, String>{};
  int _nextId = 1;

  @override
  Future<Result<Reservation>> create(CreateReservationRequest request) async {
    final payload = _payload(request);
    final previousPayload = _idempotencyPayloads[request.idempotencyKey];
    if (previousPayload != null && previousPayload != payload) {
      return const ResultFailure(
        Failure(
          'The idempotency key was reused with a different request.',
          category: FailureCategory.conflict,
        ),
      );
    }
    if (previousPayload != null) {
      return ResultSuccess(
        _reservations[_idempotencyReservationIds[request.idempotencyKey]]!,
      );
    }

    final reservation = Reservation(
      id: 'reservation-created-${_nextId++}',
      userId: _currentUserId,
      medicineId: request.medicineId,
      pharmacyBranchId: request.pharmacyBranchId,
      requestedQuantity: request.requestedQuantity,
      status: ReservationStatus.pending,
      createdAt: now,
      updatedAt: now,
    );
    _reservations[reservation.id] = reservation;
    _idempotencyPayloads[request.idempotencyKey] = payload;
    _idempotencyReservationIds[request.idempotencyKey] = reservation.id;
    return ResultSuccess(reservation);
  }

  @override
  Future<Result<Reservation>> getById(String reservationId) async {
    final reservation = _reservations[reservationId];
    if (reservation == null) {
      return const ResultFailure(
        Failure(
          'Reservation was not found.',
          category: FailureCategory.notFound,
        ),
      );
    }
    if (reservation.userId != _currentUserId) {
      return const ResultFailure(
        Failure(
          'Reservation access was denied.',
          category: FailureCategory.unauthorized,
        ),
      );
    }
    return ResultSuccess(reservation);
  }

  @override
  Future<Result<Page<Reservation>>> listMine(ReservationFilter? filter) async {
    final values = _reservations.values
        .where((reservation) => reservation.userId == _currentUserId)
        .where(
          (reservation) =>
              filter?.status == null || reservation.status == filter!.status,
        )
        .toList();
    final pageSize = filter?.pageSize ?? values.length;
    return ResultSuccess(Page<Reservation>(items: values.take(pageSize)));
  }

  @override
  Future<Result<Reservation>> cancel(String reservationId) async {
    final current = _reservations[reservationId];
    if (current == null) {
      return const ResultFailure(
        Failure(
          'Reservation was not found.',
          category: FailureCategory.notFound,
        ),
      );
    }
    if (current.userId != _currentUserId) {
      return const ResultFailure(
        Failure(
          'Reservation access was denied.',
          category: FailureCategory.unauthorized,
        ),
      );
    }
    if (current.status != ReservationStatus.pending &&
        current.status != ReservationStatus.confirmed) {
      return const ResultFailure(
        Failure(
          'Reservation cannot be cancelled in its current state.',
          category: FailureCategory.conflict,
        ),
      );
    }
    final cancelled = Reservation(
      id: current.id,
      userId: current.userId,
      medicineId: current.medicineId,
      pharmacyBranchId: current.pharmacyBranchId,
      requestedQuantity: current.requestedQuantity,
      status: ReservationStatus.cancelled,
      createdAt: current.createdAt,
      updatedAt: now,
      expiresAt: current.expiresAt,
      cancelledAt: now,
      confirmedAt: current.confirmedAt,
    );
    _reservations[current.id] = cancelled;
    return ResultSuccess(cancelled);
  }

  String _payload(CreateReservationRequest request) {
    return _requestPayload(request);
  }
}

Reservation _reservation(
  ReservationStatus status,
  String id, {
  DateTime? expiresAt,
  DateTime? cancelledAt,
  DateTime? rejectedAt,
  String? rejectionReason,
  DateTime? completedAt,
  DateTime? confirmedAt,
}) {
  return Reservation(
    id: id,
    userId: 'user-1',
    medicineId: 'medicine-1',
    pharmacyBranchId: 'branch-1',
    requestedQuantity: 1,
    status: status,
    createdAt: reservationFixtureNow,
    updatedAt: reservationFixtureNow,
    expiresAt: expiresAt,
    cancelledAt: cancelledAt,
    rejectedAt: rejectedAt,
    rejectionReason: rejectionReason,
    completedAt: completedAt,
    confirmedAt: confirmedAt,
  );
}

String _requestPayload(CreateReservationRequest request) {
  return '${request.medicineId}|${request.pharmacyBranchId}|'
      '${request.requestedQuantity}';
}
