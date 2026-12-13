import '../../../../core/error/result.dart';
import '../../domain/entities/create_reservation_request.dart';
import '../../domain/entities/reservation_filter.dart';
import '../models/reservation_model.dart';

abstract interface class ReservationDataSource {
  Future<Result<ReservationModel>> create(CreateReservationRequest request);

  Future<Result<ReservationModel>> getById(String reservationId);

  Future<Result<Page<ReservationModel>>> listMine(ReservationFilter? filter);

  Future<Result<ReservationModel>> cancel(String reservationId);
}
