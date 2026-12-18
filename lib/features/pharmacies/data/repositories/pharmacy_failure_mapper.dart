import '../../../../core/error/app_exception.dart';
import '../../../../core/error/failure.dart';
import '../datasources/pharmacy_local_data_source.dart';

/// Maps data-source and parsing exceptions into domain-safe [Failure] values.
Failure mapPharmacyError(Object error) {
  if (error is PharmacyDataSourceException) {
    return Failure(error.message, code: error.code, category: error.category);
  }
  if (error is AppException) {
    return Failure(
      error.message,
      code: error.code,
      category: FailureCategory.serviceUnavailable,
    );
  }
  if (error is FormatException || error is ArgumentError) {
    return const Failure(
      'Received invalid pharmacy data.',
      category: FailureCategory.validation,
    );
  }
  return const Failure(
    'Unable to complete pharmacy request. Please try again.',
    category: FailureCategory.serviceUnavailable,
  );
}
