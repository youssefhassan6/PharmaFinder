import 'reservation.dart';

final class ReservationFilter {
  ReservationFilter({this.status, this.pageCursor, required this.pageSize}) {
    if (pageCursor != null && pageCursor!.trim().isEmpty) {
      throw ArgumentError.value(pageCursor, 'pageCursor', 'Must not be blank.');
    }
    if (pageSize <= 0) {
      throw ArgumentError.value(pageSize, 'pageSize', 'Must be positive.');
    }
  }

  final ReservationStatus? status;
  final String? pageCursor;
  final int pageSize;
}
