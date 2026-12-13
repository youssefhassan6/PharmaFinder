import 'dart:math' as math;

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/create_reservation_request.dart';
import '../../domain/entities/reservation.dart';
import '../../domain/entities/reservation_filter.dart';
import '../models/reservation_model.dart';
import 'reservation_data_source.dart';

/// Deterministic in-memory data source for demo and local development.
///
/// The injectable failures make repository and UI error states reproducible
/// without a network or a backend service.
final class MockReservationDataSource implements ReservationDataSource {
  MockReservationDataSource({
    String currentUserId = 'demo-user',
    List<ReservationModel>? reservations,
    DateTime? now,
    this.listFailure,
    this.getFailure,
    this.createFailure,
    this.cancelFailure,
  }) : _currentUserId = currentUserId,
       _now = now ?? DateTime.utc(2026, 1, 1, 12),
       _reservations = <String, ReservationModel>{
         for (final reservation in reservations ?? _demoReservations())
           reservation.id: reservation,
       };

  final String _currentUserId;
  final DateTime _now;
  final Map<String, ReservationModel> _reservations;
  final Failure? listFailure;
  final Failure? getFailure;
  final Failure? createFailure;
  final Failure? cancelFailure;
  final Map<String, String> _idempotencyPayloads = <String, String>{};
  final Map<String, String> _idempotencyReservationIds = <String, String>{};
  int _nextId = 1;

  @override
  Future<Result<ReservationModel>> create(
    CreateReservationRequest request,
  ) async {
    final authFailure = _authenticationFailure;
    if (authFailure != null) return ResultFailure(authFailure);
    if (createFailure != null) return ResultFailure(createFailure!);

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

    final reservation = ReservationModel(
      id: 'reservation-created-${_nextId++}',
      userId: _currentUserId,
      medicineId: request.medicineId,
      pharmacyBranchId: request.pharmacyBranchId,
      requestedQuantity: request.requestedQuantity,
      // The supplied fake contract uses pending for a successful create.
      status: ReservationStatus.pending,
      createdAt: _now,
      updatedAt: _now,
    );
    _reservations[reservation.id] = reservation;
    _idempotencyPayloads[request.idempotencyKey] = payload;
    _idempotencyReservationIds[request.idempotencyKey] = reservation.id;
    return ResultSuccess(reservation);
  }

  @override
  Future<Result<ReservationModel>> getById(String reservationId) async {
    final authFailure = _authenticationFailure;
    if (authFailure != null) return ResultFailure(authFailure);
    if (getFailure != null) return ResultFailure(getFailure!);
    if (reservationId.trim().isEmpty) {
      return const ResultFailure(
        Failure(
          'Reservation ID must not be blank.',
          category: FailureCategory.validation,
        ),
      );
    }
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
  Future<Result<Page<ReservationModel>>> listMine(
    ReservationFilter? filter,
  ) async {
    final authFailure = _authenticationFailure;
    if (authFailure != null) return ResultFailure(authFailure);
    if (listFailure != null) return ResultFailure(listFailure!);

    final values = _reservations.values
        .where((reservation) => reservation.userId == _currentUserId)
        .where(
          (reservation) =>
              filter?.status == null || reservation.status == filter!.status,
        )
        .toList(growable: false);
    final pageSize = filter?.pageSize ?? math.max(values.length, 1);
    final start = int.tryParse(filter?.pageCursor ?? '0');
    if (start == null || start < 0 || start > values.length) {
      return const ResultFailure(
        Failure('Invalid page cursor.', category: FailureCategory.validation),
      );
    }
    final end = math.min(start + pageSize, values.length);
    return ResultSuccess(
      Page<ReservationModel>(
        items: values.sublist(start, end),
        nextCursor: end < values.length ? '$end' : null,
      ),
    );
  }

  @override
  Future<Result<ReservationModel>> cancel(String reservationId) async {
    final authFailure = _authenticationFailure;
    if (authFailure != null) return ResultFailure(authFailure);
    if (cancelFailure != null) return ResultFailure(cancelFailure!);
    final currentResult = await getById(reservationId);
    if (currentResult is ResultFailure<ReservationModel>) {
      return ResultFailure(currentResult.failure);
    }
    final current = (currentResult as ResultSuccess<ReservationModel>).value;
    if (current.status != ReservationStatus.pending &&
        current.status != ReservationStatus.confirmed) {
      return const ResultFailure(
        Failure(
          'Reservation cannot be cancelled in its current state.',
          category: FailureCategory.conflict,
        ),
      );
    }
    final cancelled = ReservationModel(
      id: current.id,
      userId: current.userId,
      medicineId: current.medicineId,
      pharmacyBranchId: current.pharmacyBranchId,
      requestedQuantity: current.requestedQuantity,
      status: ReservationStatus.cancelled,
      createdAt: current.createdAt,
      updatedAt: _now,
      expiresAt: current.expiresAt,
      cancelledAt: _now,
      rejectionReason: current.rejectionReason,
      rejectedAt: current.rejectedAt,
      completedAt: current.completedAt,
      confirmedAt: current.confirmedAt,
    );
    _reservations[current.id] = cancelled;
    return ResultSuccess(cancelled);
  }

  Failure? get _authenticationFailure {
    if (_currentUserId.trim().isNotEmpty) return null;
    return const Failure(
      'Please sign in to manage reservations.',
      category: FailureCategory.unauthenticated,
    );
  }

  String _payload(CreateReservationRequest request) {
    return '${request.medicineId}|${request.pharmacyBranchId}|'
        '${request.requestedQuantity}';
  }
}

List<ReservationModel> _demoReservations() {
  final now = DateTime.utc(2026, 1, 1, 12);
  return <ReservationModel>[
    ReservationModel(
      id: 'reservation-pending',
      userId: 'demo-user',
      medicineId: 'medicine-1',
      pharmacyBranchId: 'branch-1',
      requestedQuantity: 1,
      status: ReservationStatus.pending,
      createdAt: now,
      updatedAt: now,
    ),
    ReservationModel(
      id: 'reservation-confirmed',
      userId: 'demo-user',
      medicineId: 'medicine-2',
      pharmacyBranchId: 'branch-2',
      requestedQuantity: 2,
      status: ReservationStatus.confirmed,
      createdAt: now,
      updatedAt: now,
      confirmedAt: now,
    ),
    ReservationModel(
      id: 'reservation-completed',
      userId: 'demo-user',
      medicineId: 'medicine-1',
      pharmacyBranchId: 'branch-3',
      requestedQuantity: 1,
      status: ReservationStatus.completed,
      createdAt: now,
      updatedAt: now,
      completedAt: now,
    ),
  ];
}
