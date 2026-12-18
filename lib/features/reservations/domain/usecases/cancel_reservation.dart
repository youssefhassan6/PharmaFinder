import '../../../../core/error/result.dart';
import '../entities/reservation.dart';
import '../repositories/reservation_repository.dart';

final class CancelReservation {
  const CancelReservation(this._repository);

  final ReservationRepository _repository;

  Future<Result<Reservation>> call(String reservationId) {
    return _repository.cancel(reservationId);
  }
}
