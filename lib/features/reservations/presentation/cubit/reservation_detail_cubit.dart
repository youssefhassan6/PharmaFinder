import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/models/async_state.dart';
import '../../domain/entities/reservation.dart';
import '../../domain/usecases/get_reservation.dart';

final class ReservationDetailCubit extends Cubit<AsyncState<Reservation>> {
  ReservationDetailCubit(this._getReservation)
    : super(const AsyncInitial<Reservation>());

  final GetReservation _getReservation;

  Future<void> load(String reservationId) async {
    emit(const AsyncLoading<Reservation>());
    final result = await _getReservation(reservationId);
    if (isClosed) return;
    emit(
      result.fold(
        onSuccess: AsyncSuccess<Reservation>.new,
        onFailure: AsyncFailure<Reservation>.new,
      ),
    );
  }
}
