import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../shared/models/async_state.dart';
import '../../domain/entities/reservation.dart';
import '../../domain/entities/reservation_filter.dart';
import '../../domain/usecases/cancel_reservation.dart';
import '../../domain/usecases/list_my_reservations.dart';

final class ReservationListState {
  const ReservationListState({
    required this.content,
    this.cancellingReservationId,
    this.actionFailure,
  });

  const ReservationListState.initial()
    : content = const AsyncInitial<Page<Reservation>>(),
      cancellingReservationId = null,
      actionFailure = null;

  final AsyncState<Page<Reservation>> content;
  final String? cancellingReservationId;
  final Failure? actionFailure;

  ReservationListState copyWith({
    AsyncState<Page<Reservation>>? content,
    String? cancellingReservationId,
    Failure? actionFailure,
    bool clearCancellingReservationId = false,
    bool clearActionFailure = false,
  }) {
    return ReservationListState(
      content: content ?? this.content,
      cancellingReservationId: clearCancellingReservationId
          ? null
          : cancellingReservationId ?? this.cancellingReservationId,
      actionFailure: clearActionFailure
          ? null
          : actionFailure ?? this.actionFailure,
    );
  }
}

final class ReservationListCubit extends Cubit<ReservationListState> {
  ReservationListCubit({
    required ListMyReservations listReservations,
    required CancelReservation cancelReservation,
  }) : _listReservations = listReservations,
       _cancelReservation = cancelReservation,
       super(const ReservationListState.initial());

  final ListMyReservations _listReservations;
  final CancelReservation _cancelReservation;
  ReservationFilter? _filter;

  Future<void> load({ReservationFilter? filter}) async {
    _filter = filter ?? _filter;
    emit(
      state.copyWith(
        content: const AsyncLoading<Page<Reservation>>(),
        clearActionFailure: true,
      ),
    );
    final result = await _listReservations(_filter);
    if (isClosed) return;
    emit(
      state.copyWith(
        content: result.fold(
          onSuccess: AsyncSuccess<Page<Reservation>>.new,
          onFailure: AsyncFailure<Page<Reservation>>.new,
        ),
      ),
    );
  }

  Future<void> cancel(String reservationId) async {
    if (state.cancellingReservationId != null) return;
    emit(
      state.copyWith(
        cancellingReservationId: reservationId,
        clearActionFailure: true,
      ),
    );
    final result = await _cancelReservation(reservationId);
    if (isClosed) return;
    result.fold(
      onSuccess: (cancelled) {
        final current = state.content;
        if (current is AsyncSuccess<Page<Reservation>>) {
          final items = current.data.items
              .map((item) => item.id == cancelled.id ? cancelled : item)
              .toList();
          emit(
            state.copyWith(
              content: AsyncSuccess<Page<Reservation>>(
                Page<Reservation>(
                  items: items,
                  nextCursor: current.data.nextCursor,
                ),
              ),
              clearCancellingReservationId: true,
              clearActionFailure: true,
            ),
          );
        } else {
          emit(state.copyWith(clearCancellingReservationId: true));
          load(filter: _filter);
        }
      },
      onFailure: (failure) => emit(
        state.copyWith(
          clearCancellingReservationId: true,
          actionFailure: failure,
        ),
      ),
    );
  }
}
