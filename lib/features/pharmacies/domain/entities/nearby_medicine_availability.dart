import 'location.dart';
import 'medicine_availability_lookup.dart';
import 'pharmacy_branch.dart';

final class NearbyMedicineAvailabilityQuery {
  NearbyMedicineAvailabilityQuery({
    required this.medicineId,
    required this.customerLocation,
    required this.radiusMeters,
    this.pageCursor,
    required this.pageSize,
  }) {
    _validateNonBlank(medicineId, 'medicineId');
    if (!radiusMeters.isFinite || radiusMeters <= 0) {
      throw ArgumentError.value(
        radiusMeters,
        'radiusMeters',
        'Must be positive.',
      );
    }
    if (pageCursor != null && pageCursor!.trim().isEmpty) {
      throw ArgumentError.value(pageCursor, 'pageCursor', 'Must not be blank.');
    }
    if (pageSize <= 0) {
      throw ArgumentError.value(pageSize, 'pageSize', 'Must be positive.');
    }
  }

  final String medicineId;
  final Location customerLocation;
  final double radiusMeters;
  final String? pageCursor;
  final int pageSize;
}

final class NearbyMedicineAvailabilityResult {
  NearbyMedicineAvailabilityResult({
    required this.branch,
    required this.availability,
    required this.distanceMeters,
  }) {
    if (!distanceMeters.isFinite || distanceMeters < 0) {
      throw ArgumentError.value(
        distanceMeters,
        'distanceMeters',
        'Must be finite and non-negative.',
      );
    }
    if (availability.pharmacyBranchId != branch.id) {
      throw ArgumentError('Availability must belong to the result branch.');
    }
  }

  final PharmacyBranch branch;
  final MedicineAvailabilityLookup availability;
  final double distanceMeters;
}

void _validateNonBlank(String value, String field) {
  if (value.trim().isEmpty) {
    throw ArgumentError.value(value, field, 'Must not be blank.');
  }
}
