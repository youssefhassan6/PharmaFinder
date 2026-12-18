import '../../../../core/error/result.dart';
import '../../domain/entities/create_reservation_request.dart';
import '../../domain/entities/reservation.dart';
import '../../domain/entities/reservation_filter.dart';
import '../../domain/repositories/reservation_repository.dart';
import '../datasources/mock_reservation_data_source.dart';
import '../datasources/reservation_data_source.dart';

/// Repository adapter for the deterministic demo data source.
final class MockReservationRepository implements ReservationRepository {
  MockReservationRepository({ReservationDataSource? dataSource})
    : _dataSource = dataSource ?? MockReservationDataSource();

  final ReservationDataSource _dataSource;

  @override
  Future<Result<Reservation>> create(CreateReservationRequest request) async {
    final result = await _dataSource.create(request);
    return result.fold(
      onSuccess: (model) => ResultSuccess(model.toEntity()),
      onFailure: ResultFailure.new,
    );
  }

  @override
  Future<Result<Reservation>> getById(String reservationId) async {
    final result = await _dataSource.getById(reservationId);
    return result.fold(
      onSuccess: (model) => ResultSuccess(model.toEntity()),
      onFailure: ResultFailure.new,
    );
  }

  @override
  Future<Result<Page<Reservation>>> listMine(ReservationFilter? filter) async {
    final result = await _dataSource.listMine(filter);
    return result.fold(
      onSuccess: (page) => ResultSuccess(
        Page<Reservation>(
          items: page.items.map((model) => model.toEntity()),
          nextCursor: page.nextCursor,
        ),
      ),
      onFailure: ResultFailure.new,
    );
  }

  @override
  Future<Result<Reservation>> cancel(String reservationId) async {
    final result = await _dataSource.cancel(reservationId);
    return result.fold(
      onSuccess: (model) => ResultSuccess(model.toEntity()),
      onFailure: ResultFailure.new,
    );
  }
}
