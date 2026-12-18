import 'dart:convert';
import 'dart:math' as math;

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/medicine.dart';
import '../../domain/entities/medicine_query.dart';
import '../../domain/repositories/medicine_repository.dart';
import '../datasources/medicine_local_data_source.dart';

/// Mock-backed implementation of [MedicineRepository].
///
/// The implementation is deterministic: results are filtered, ordered, and
/// paginated in memory. Infrastructure-specific exceptions are mapped to the
/// shared domain failure vocabulary at this boundary.
final class MedicineRepositoryImpl implements MedicineRepository {
  MedicineRepositoryImpl(this._dataSource);

  final MedicineLocalDataSource _dataSource;

  static const String _cursorPrefix = 'medicine_search:v1:';

  static const Failure _invalidCursorFailure = Failure(
    'The search request is invalid. Please start a new search.',
    code: 'medicine_search.invalid_cursor',
    category: FailureCategory.validation,
  );

  static const Failure _invalidDataFailure = Failure(
    'The medicine catalog could not be read.',
    code: 'medicine_search.invalid_catalog',
    category: FailureCategory.validation,
  );

  static const Failure _unavailableFailure = Failure(
    'We could not load medicines. Please try again.',
    code: 'medicine_search.unavailable',
    category: FailureCategory.serviceUnavailable,
  );

  @override
  Future<Result<Page<Medicine>>> search(MedicineQuery query) async {
    final offset = _decodeCursor(query.pageCursor);
    if (offset == null) {
      return const ResultFailure<Page<Medicine>>(_invalidCursorFailure);
    }

    try {
      final medicines = _orderMedicines(
        (await _dataSource.fetchCatalog())
            .map((model) => model.toDomain())
            .toList(growable: false),
      );

      final normalizedText = _normalize(query.text);
      final matches = normalizedText == null
          ? medicines
          : medicines
                .where((medicine) => _matches(medicine, normalizedText))
                .toList(growable: false);

      if (offset > matches.length) {
        return const ResultFailure<Page<Medicine>>(_invalidCursorFailure);
      }

      final end = math.min(offset + query.pageSize, matches.length);
      final items = matches.sublist(offset, end);
      final nextCursor = end < matches.length ? _encodeCursor(end) : null;

      return ResultSuccess<Page<Medicine>>(
        Page<Medicine>(items: items, nextCursor: nextCursor),
      );
    } on ArgumentError {
      return const ResultFailure<Page<Medicine>>(_invalidDataFailure);
    } on Exception {
      return const ResultFailure<Page<Medicine>>(_unavailableFailure);
    }
  }

  @override
  Future<Result<Medicine>> getById(String medicineId) async {
    final normalizedId = medicineId.trim();
    if (normalizedId.isEmpty) {
      return const ResultFailure<Medicine>(
        Failure(
          'A medicine ID is required.',
          code: 'medicine_search.missing_id',
          category: FailureCategory.validation,
        ),
      );
    }

    try {
      final models = await _dataSource.fetchCatalog();
      for (final model in models) {
        if (model.id == normalizedId) {
          return ResultSuccess<Medicine>(model.toDomain());
        }
      }

      return const ResultFailure<Medicine>(
        Failure(
          'Medicine was not found.',
          code: 'medicine_search.not_found',
          category: FailureCategory.notFound,
        ),
      );
    } on ArgumentError {
      return const ResultFailure<Medicine>(_invalidDataFailure);
    } on Exception {
      return const ResultFailure<Medicine>(_unavailableFailure);
    }
  }

  static bool _matches(Medicine medicine, String normalizedText) {
    return medicine.displayName.toLowerCase().contains(normalizedText) ||
        (medicine.genericName?.toLowerCase().contains(normalizedText) ??
            false) ||
        (medicine.brandName?.toLowerCase().contains(normalizedText) ?? false);
  }

  /// Orders by public display name, then by catalog position.
  ///
  /// IDs are deliberately not used for ordering: the integration contract
  /// treats them as opaque values that are compared for equality only.
  static List<Medicine> _orderMedicines(List<Medicine> medicines) {
    final indexed = <MapEntry<int, Medicine>>[
      for (var index = 0; index < medicines.length; index++)
        MapEntry<int, Medicine>(index, medicines[index]),
    ];

    indexed.sort((a, b) {
      final byName = a.value.displayName.toLowerCase().compareTo(
        b.value.displayName.toLowerCase(),
      );
      if (byName != 0) return byName;
      return a.key.compareTo(b.key);
    });

    return indexed.map((entry) => entry.value).toList(growable: false);
  }

  static String? _normalize(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed.toLowerCase();
  }

  static String _encodeCursor(int offset) {
    return base64Url.encode(utf8.encode('$_cursorPrefix$offset'));
  }

  static int? _decodeCursor(String? cursor) {
    if (cursor == null) return 0;

    try {
      final decoded = utf8.decode(base64Url.decode(cursor));
      if (!decoded.startsWith(_cursorPrefix)) return null;

      final offset = int.tryParse(decoded.substring(_cursorPrefix.length));
      if (offset == null || offset < 0) return null;
      return offset;
    } on FormatException {
      return null;
    }
  }
}
