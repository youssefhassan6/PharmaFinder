import '../../../../core/error/result.dart';
import '../entities/reservation.dart';
import '../repositories/reservation_repository.dart';

final class GetReservation {
  const GetReservation(this._repository);

  final ReservationRepository _repository;

  Future<Result<Reservation>> call(String reservationId) {
    return _repository.getById(reservationId);
  }
}
