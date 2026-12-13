final class Medicine {
  Medicine({
    required this.id,
    required this.displayName,
    this.genericName,
    this.brandName,
    this.strength,
    this.dosageForm,
    this.description,
    required this.requiresPrescription,
  }) {
    _validateNonBlank(id, 'id');
    _validateNonBlank(displayName, 'displayName');
    _validateOptional(genericName, 'genericName');
    _validateOptional(brandName, 'brandName');
    _validateOptional(strength, 'strength');
    _validateOptional(dosageForm, 'dosageForm');
    _validateOptional(description, 'description');
  }

  final String id;
  final String displayName;
  final String? genericName;
  final String? brandName;
  final String? strength;
  final String? dosageForm;
  final String? description;
  final bool requiresPrescription;
}

void _validateNonBlank(String value, String field) {
  if (value.trim().isEmpty) {
    throw ArgumentError.value(value, field, 'Must not be blank.');
  }
}

void _validateOptional(String? value, String field) {
  if (value != null) {
    _validateNonBlank(value, field);
  }
}
