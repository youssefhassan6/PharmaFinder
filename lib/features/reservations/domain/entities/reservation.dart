enum ReservationStatus {
  pending,
  confirmed,
  cancelled,
  rejected,
  expired,
  completed,
}

final class Reservation {
  Reservation({
    required this.id,
    required this.userId,
    required this.medicineId,
    required this.pharmacyBranchId,
    required this.requestedQuantity,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.expiresAt,
    this.cancelledAt,
    this.rejectionReason,
    this.rejectedAt,
    this.completedAt,
    this.confirmedAt,
  }) {
    for (final entry in <String, String>{
      'id': id,
      'userId': userId,
      'medicineId': medicineId,
      'pharmacyBranchId': pharmacyBranchId,
    }.entries) {
      _validateNonBlank(entry.value, entry.key);
    }
    if (requestedQuantity <= 0) {
      throw ArgumentError.value(
        requestedQuantity,
        'requestedQuantity',
        'Must be positive.',
      );
    }
    _validateUtc(createdAt, 'createdAt');
    _validateUtc(updatedAt, 'updatedAt');
    _validateUtc(expiresAt, 'expiresAt');
    _validateUtc(cancelledAt, 'cancelledAt');
    _validateUtc(rejectedAt, 'rejectedAt');
    _validateUtc(completedAt, 'completedAt');
    _validateUtc(confirmedAt, 'confirmedAt');

    if (status == ReservationStatus.cancelled && cancelledAt == null) {
      throw ArgumentError('Cancelled reservations require cancelledAt.');
    }
    if (status == ReservationStatus.rejected && rejectedAt == null) {
      throw ArgumentError('Rejected reservations require rejectedAt.');
    }
    if (status == ReservationStatus.completed && completedAt == null) {
      throw ArgumentError('Completed reservations require completedAt.');
    }
    if (status != ReservationStatus.rejected && rejectedAt != null) {
      throw ArgumentError('Only rejected reservations may have rejectedAt.');
    }
    if (rejectionReason != null && rejectionReason!.trim().isEmpty) {
      throw ArgumentError.value(
        rejectionReason,
        'rejectionReason',
        'Must not be blank.',
      );
    }
  }

  final String id;
  final String userId;
  final String medicineId;
  final String pharmacyBranchId;
  final int requestedQuantity;
  final ReservationStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? expiresAt;
  final DateTime? cancelledAt;
  final String? rejectionReason;
  final DateTime? rejectedAt;
  final DateTime? completedAt;
  final DateTime? confirmedAt;

  static bool canTransition(ReservationStatus from, ReservationStatus to) {
    return switch (from) {
      ReservationStatus.pending => <ReservationStatus>{
        ReservationStatus.confirmed,
        ReservationStatus.cancelled,
        ReservationStatus.rejected,
        ReservationStatus.expired,
      }.contains(to),
      ReservationStatus.confirmed => <ReservationStatus>{
        ReservationStatus.cancelled,
        ReservationStatus.expired,
        ReservationStatus.completed,
      }.contains(to),
      ReservationStatus.cancelled ||
      ReservationStatus.rejected ||
      ReservationStatus.expired ||
      ReservationStatus.completed => false,
    };
  }
}

void _validateNonBlank(String value, String field) {
  if (value.trim().isEmpty) {
    throw ArgumentError.value(value, field, 'Must not be blank.');
  }
}

void _validateUtc(DateTime? value, String field) {
  if (value != null && !value.isUtc) {
    throw ArgumentError.value(value, field, 'Must be UTC.');
  }
}
