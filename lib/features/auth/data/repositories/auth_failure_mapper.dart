import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../datasources/mock_auth_data_source.dart';

const Failure authConflictFailure = Failure(
  'An account already exists for this email.',
  code: 'auth.account_exists',
  category: FailureCategory.conflict,
);

const Failure authInvalidCredentialsFailure = Failure(
  'The email or password was not accepted.',
  code: 'auth.invalid_credentials',
  category: FailureCategory.unauthorized,
);

const Failure authValidationFailure = Failure(
  'Please check the information you entered.',
  code: 'auth.validation',
  category: FailureCategory.validation,
);

const Failure authNetworkFailure = Failure(
  'We could not reach the sign-in service. Check your connection and try again.',
  code: 'auth.network',
  category: FailureCategory.network,
);

const Failure authServiceUnavailableFailure = Failure(
  'Sign-in is temporarily unavailable. Please try again.',
  code: 'auth.service_unavailable',
  category: FailureCategory.serviceUnavailable,
);

const Failure authUnauthenticatedFailure = Failure(
  'Please sign in to continue.',
  code: 'auth.unauthenticated',
  category: FailureCategory.unauthenticated,
);

const Failure authUnexpectedFailure = Failure(
  'Something went wrong. Please try again.',
  code: 'auth.unexpected',
  category: FailureCategory.serviceUnavailable,
);

/// Maps feature-private data failures to the shared domain vocabulary.
///
/// User-facing copy lives here at the repository boundary, never in a data
/// source and never in a domain model.
Failure mapAuthDataFailure(Object error) {
  if (error is AuthDataException) {
    return switch (error.kind) {
      AuthDataFailure.conflict => authConflictFailure,
      AuthDataFailure.invalidCredentials => authInvalidCredentialsFailure,
      AuthDataFailure.validation => authValidationFailure,
      AuthDataFailure.network => authNetworkFailure,
      AuthDataFailure.serviceUnavailable => authServiceUnavailableFailure,
      AuthDataFailure.unauthenticated => authUnauthenticatedFailure,
    };
  }
  if (error is ArgumentError) {
    return authValidationFailure;
  }
  return authUnexpectedFailure;
}

/// Runs a value-returning auth operation and converts failures to [Result].
Future<Result<T>> runAuthOperation<T>(Future<T> Function() operation) async {
  try {
    return ResultSuccess<T>(await operation());
  } on AuthDataException catch (error) {
    return ResultFailure<T>(mapAuthDataFailure(error));
  } on ArgumentError {
    return ResultFailure<T>(authValidationFailure);
  } on Exception {
    return ResultFailure<T>(authUnexpectedFailure);
  }
}

/// Runs a void auth operation and converts failures to [Result].
Future<Result<void>> runAuthVoidOperation(
  Future<void> Function() operation,
) async {
  try {
    await operation();
    return const ResultSuccess<void>(null);
  } on AuthDataException catch (error) {
    return ResultFailure<void>(mapAuthDataFailure(error));
  } on ArgumentError {
    return ResultFailure<void>(authValidationFailure);
  } on Exception {
    return ResultFailure<void>(authUnexpectedFailure);
  }
}
