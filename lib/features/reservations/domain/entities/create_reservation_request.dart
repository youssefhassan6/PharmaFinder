final class CreateReservationRequest {
  CreateReservationRequest({
    required this.medicineId,
    required this.pharmacyBranchId,
    required this.requestedQuantity,
    required this.idempotencyKey,
  }) {
    _validateNonBlank(medicineId, 'medicineId');
    _validateNonBlank(pharmacyBranchId, 'pharmacyBranchId');
    _validateNonBlank(idempotencyKey, 'idempotencyKey');
    if (requestedQuantity <= 0) {
      throw ArgumentError.value(
        requestedQuantity,
        'requestedQuantity',
        'Must be positive.',
      );
    }
  }

  final String medicineId;
  final String pharmacyBranchId;
  final int requestedQuantity;
  final String idempotencyKey;
}

void _validateNonBlank(String value, String field) {
  if (value.trim().isEmpty) {
    throw ArgumentError.value(value, field, 'Must not be blank.');
  }
}
