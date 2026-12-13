enum MedicineAvailabilityStatus { available, unavailable, unknown }

final class MedicineAvailability {
  MedicineAvailability({
    required this.medicineId,
    required this.pharmacyBranchId,
    required this.status,
    required this.observedAt,
    this.validUntil,
    this.lastUpdatedAt,
  }) {
    _validateNonBlank(medicineId, 'medicineId');
    _validateNonBlank(pharmacyBranchId, 'pharmacyBranchId');
    _validateUtc(observedAt, 'observedAt');
    _validateUtc(validUntil, 'validUntil');
    _validateUtc(lastUpdatedAt, 'lastUpdatedAt');
  }

  final String medicineId;
  final String pharmacyBranchId;
  final MedicineAvailabilityStatus status;
  final DateTime observedAt;
  final DateTime? validUntil;
  final DateTime? lastUpdatedAt;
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
