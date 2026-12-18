import '../../../../core/error/result.dart';
import '../entities/reservation.dart';
import '../entities/reservation_filter.dart';
import '../repositories/reservation_repository.dart';

final class ListMyReservations {
  const ListMyReservations(this._repository);

  final ReservationRepository _repository;

  Future<Result<Page<Reservation>>> call(ReservationFilter? filter) {
    return _repository.listMine(filter);
  }
}
