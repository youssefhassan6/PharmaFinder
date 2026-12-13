import '../../../../core/error/result.dart';
import '../entities/create_reservation_request.dart';
import '../entities/reservation.dart';
import '../entities/reservation_filter.dart';

abstract interface class ReservationRepository {
  Future<Result<Reservation>> create(CreateReservationRequest request);

  Future<Result<Reservation>> getById(String reservationId);

  Future<Result<Page<Reservation>>> listMine(ReservationFilter? filter);

  Future<Result<Reservation>> cancel(String reservationId);
}
