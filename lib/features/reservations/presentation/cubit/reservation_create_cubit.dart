import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/models/async_state.dart';
import '../../domain/entities/create_reservation_request.dart';
import '../../domain/entities/reservation.dart';
import '../../domain/usecases/create_reservation.dart';

final class ReservationCreateCubit extends Cubit<AsyncState<Reservation>> {
  ReservationCreateCubit(this._createReservation)
    : super(const AsyncInitial<Reservation>());

  final CreateReservation _createReservation;
  String? _activeFingerprint;
  String? _activeIdempotencyKey;
  CreateReservationRequest? _lastRequest;
  int _nextGeneratedKey = 1;

  Future<void> submit(CreateReservationRequest request) async {
    final resolvedRequest = _resolveRequest(request);
    _lastRequest = resolvedRequest;
    emit(const AsyncLoading<Reservation>());
    final result = await _createReservation(resolvedRequest);
    if (isClosed) return;
    emit(
      result.fold(
        onSuccess: AsyncSuccess<Reservation>.new,
        onFailure: AsyncFailure<Reservation>.new,
      ),
    );
  }

  Future<void> submitFields({
    required String medicineId,
    required String pharmacyBranchId,
    required int requestedQuantity,
    String? idempotencyKey,
  }) {
    final key = idempotencyKey ?? 'reservation-action-${_nextGeneratedKey++}';
    return submit(
      CreateReservationRequest(
        medicineId: medicineId,
        pharmacyBranchId: pharmacyBranchId,
        requestedQuantity: requestedQuantity,
        idempotencyKey: key,
      ),
    );
  }

  Future<void> retry() async {
    final request = _lastRequest;
    if (request != null) await submit(request);
  }

  CreateReservationRequest _resolveRequest(CreateReservationRequest request) {
    final fingerprint =
        '${request.medicineId}|${request.pharmacyBranchId}|'
        '${request.requestedQuantity}';
    if (fingerprint == _activeFingerprint && _activeIdempotencyKey != null) {
      return CreateReservationRequest(
        medicineId: request.medicineId,
        pharmacyBranchId: request.pharmacyBranchId,
        requestedQuantity: request.requestedQuantity,
        idempotencyKey: _activeIdempotencyKey!,
      );
    }

    final key = _activeIdempotencyKey == request.idempotencyKey
        ? 'reservation-action-${_nextGeneratedKey++}'
        : request.idempotencyKey;
    _activeFingerprint = fingerprint;
    _activeIdempotencyKey = key;
    return CreateReservationRequest(
      medicineId: request.medicineId,
      pharmacyBranchId: request.pharmacyBranchId,
      requestedQuantity: request.requestedQuantity,
      idempotencyKey: key,
    );
  }
}
