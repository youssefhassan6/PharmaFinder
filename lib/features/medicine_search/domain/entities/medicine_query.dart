final class MedicineQuery {
  MedicineQuery({this.text, this.pageCursor, required this.pageSize}) {
    _validateOptional(text, 'text');
    _validateOptional(pageCursor, 'pageCursor');
    if (pageSize <= 0) {
      throw ArgumentError.value(pageSize, 'pageSize', 'Must be positive.');
    }
  }

  final String? text;
  final String? pageCursor;
  final int pageSize;
}

void _validateOptional(String? value, String field) {
  if (value != null && value.trim().isEmpty) {
    throw ArgumentError.value(value, field, 'Must not be blank.');
  }
}
