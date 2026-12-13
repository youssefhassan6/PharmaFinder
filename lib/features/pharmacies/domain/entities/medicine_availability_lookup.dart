import 'medicine_availability.dart';

enum MedicineAvailabilityLookupState {
  available,
  unavailable,
  unknown,
  stale,
  missing,
}

final class MedicineAvailabilityLookup {
  MedicineAvailabilityLookup({
    required this.medicineId,
    required this.pharmacyBranchId,
    required this.state,
    this.record,
  }) {
    _validateNonBlank(medicineId, 'medicineId');
    _validateNonBlank(pharmacyBranchId, 'pharmacyBranchId');
    if (state == MedicineAvailabilityLookupState.missing && record != null) {
      throw ArgumentError('Missing availability cannot contain a record.');
    }
    if (state != MedicineAvailabilityLookupState.missing && record == null) {
      throw ArgumentError('A non-missing availability must contain a record.');
    }
    if (record != null &&
        (record!.medicineId != medicineId ||
            record!.pharmacyBranchId != pharmacyBranchId)) {
      throw ArgumentError('Availability record IDs must match the lookup IDs.');
    }
    if (record != null) {
      final expectedStatus = switch (state) {
        MedicineAvailabilityLookupState.available =>
          MedicineAvailabilityStatus.available,
        MedicineAvailabilityLookupState.unavailable =>
          MedicineAvailabilityStatus.unavailable,
        MedicineAvailabilityLookupState.unknown =>
          MedicineAvailabilityStatus.unknown,
        MedicineAvailabilityLookupState.stale => null,
        MedicineAvailabilityLookupState.missing => null,
      };
      if (expectedStatus != null && record!.status != expectedStatus) {
        throw ArgumentError('Lookup state must match availability status.');
      }
    }
  }

  factory MedicineAvailabilityLookup.missing({
    required String medicineId,
    required String pharmacyBranchId,
  }) {
    return MedicineAvailabilityLookup(
      medicineId: medicineId,
      pharmacyBranchId: pharmacyBranchId,
      state: MedicineAvailabilityLookupState.missing,
    );
  }

  final String medicineId;
  final String pharmacyBranchId;
  final MedicineAvailabilityLookupState state;
  final MedicineAvailability? record;
}

void _validateNonBlank(String value, String field) {
  if (value.trim().isEmpty) {
    throw ArgumentError.value(value, field, 'Must not be blank.');
  }
}
