import 'reservation_list_cubit.dart';

/// Conventional feature-level name for the history/cancellation Cubit.
///
/// The explicit list name remains available for screens that have more than
/// one reservation workflow; both names use the same immutable state.
typedef ReservationCubit = ReservationListCubit;
typedef ReservationState = ReservationListState;
