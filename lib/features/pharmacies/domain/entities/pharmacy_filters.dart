final class PharmacyFilter {
  PharmacyFilter({this.text}) {
    _validateOptional(text, 'text');
  }

  final String? text;
}

final class BranchFilter {
  BranchFilter({this.text}) {
    _validateOptional(text, 'text');
  }

  final String? text;
}

void _validateOptional(String? value, String field) {
  if (value != null && value.trim().isEmpty) {
    throw ArgumentError.value(value, field, 'Must not be blank.');
  }
}
