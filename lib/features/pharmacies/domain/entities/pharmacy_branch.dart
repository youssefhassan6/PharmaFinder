import 'location.dart';
import 'opening_hours.dart';

final class PharmacyBranch {
  PharmacyBranch({
    required this.id,
    required this.pharmacyId,
    required this.displayName,
    required this.location,
    required this.addressLabel,
    this.phoneNumber,
    this.openingHours,
    required this.isActive,
  }) {
    _validateNonBlank(id, 'id');
    _validateNonBlank(pharmacyId, 'pharmacyId');
    _validateNonBlank(displayName, 'displayName');
    _validateNonBlank(addressLabel, 'addressLabel');
    if (phoneNumber != null && phoneNumber!.trim().isEmpty) {
      throw ArgumentError.value(
        phoneNumber,
        'phoneNumber',
        'Must not be blank.',
      );
    }
  }

  final String id;
  final String pharmacyId;
  final String displayName;
  final Location location;
  final String addressLabel;
  final String? phoneNumber;
  final OpeningHours? openingHours;
  final bool isActive;
}

void _validateNonBlank(String value, String field) {
  if (value.trim().isEmpty) {
    throw ArgumentError.value(value, field, 'Must not be blank.');
  }
}
