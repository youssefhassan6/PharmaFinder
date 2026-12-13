import '../../../../core/error/result.dart';
import '../entities/location.dart';

/// Permission and service states for resolving the customer's location.
enum LocationPermissionStatus {
  granted,
  denied,
  permanentlyDenied,
  serviceDisabled,
}

/// Outcome returned by [CustomerLocationService].
sealed class CustomerLocationOutcome {
  const CustomerLocationOutcome();
}

/// Location access is granted and coordinates are available.
final class CustomerLocationGranted extends CustomerLocationOutcome {
  const CustomerLocationGranted(this.location);

  final Location location;
}

/// Location access is blocked by permission or disabled device services.
final class CustomerLocationPermissionBlocked extends CustomerLocationOutcome {
  const CustomerLocationPermissionBlocked(this.status, {this.message});

  final LocationPermissionStatus status;
  final String? message;
}

/// Technology-independent abstraction for resolving customer coordinates
/// without coupling the feature to a specific GPS or map SDK.
abstract interface class CustomerLocationService {
  Future<Result<CustomerLocationOutcome>> getCurrentLocation({
    bool requestPermission = true,
  });
}
