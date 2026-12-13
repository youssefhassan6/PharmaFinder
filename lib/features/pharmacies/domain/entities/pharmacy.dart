final class Pharmacy {
  Pharmacy({
    required this.id,
    required this.displayName,
    this.description,
    required this.isActive,
  }) {
    _validateNonBlank(id, 'id');
    _validateNonBlank(displayName, 'displayName');
    if (description != null && description!.trim().isEmpty) {
      throw ArgumentError.value(
        description,
        'description',
        'Must not be blank.',
      );
    }
  }

  final String id;
  final String displayName;
  final String? description;
  final bool isActive;
}

void _validateNonBlank(String value, String field) {
  if (value.trim().isEmpty) {
    throw ArgumentError.value(value, field, 'Must not be blank.');
  }
}
