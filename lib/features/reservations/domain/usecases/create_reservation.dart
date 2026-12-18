import '../../../../core/error/result.dart';
import '../entities/create_reservation_request.dart';
import '../entities/reservation.dart';
import '../repositories/reservation_repository.dart';

final class CreateReservation {
  const CreateReservation(this._repository);

  final ReservationRepository _repository;

  Future<Result<Reservation>> call(CreateReservationRequest request) {
    return _repository.create(request);
  }
}
