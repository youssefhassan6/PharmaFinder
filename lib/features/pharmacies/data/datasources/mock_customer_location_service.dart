import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/location.dart';
import '../../domain/repositories/customer_location_service.dart';

/// Deterministic mock implementation of [CustomerLocationService].
///
/// Simulates permission states, disabled location services, and failures
/// without requiring device location hardware or external packages.
final class MockCustomerLocationService implements CustomerLocationService {
  MockCustomerLocationService({
    Location? location,
    LocationPermissionStatus permissionStatus = LocationPermissionStatus.granted,
    Failure? simulatedFailure,
  }) : _location = location ?? Location(latitude: 30.0444, longitude: 31.2357),
       _permissionStatus = permissionStatus,
       _simulatedFailure = simulatedFailure;

  Location _location;
  LocationPermissionStatus _permissionStatus;
  Failure? _simulatedFailure;

  /// Updates the deterministic mock scenario for tests or demo toggles.
  void configureScenario({
    Location? location,
    LocationPermissionStatus? permissionStatus,
    Failure? simulatedFailure,
    bool clearFailure = false,
  }) {
    if (location != null) {
      _location = location;
    }
    if (permissionStatus != null) {
      _permissionStatus = permissionStatus;
    }
    if (clearFailure) {
      _simulatedFailure = null;
    } else if (simulatedFailure != null) {
      _simulatedFailure = simulatedFailure;
    }
  }

  @override
  Future<Result<CustomerLocationOutcome>> getCurrentLocation({
    bool requestPermission = true,
  }) async {
    final failure = _simulatedFailure;
    if (failure != null) {
      return ResultFailure<CustomerLocationOutcome>(failure);
    }

    return switch (_permissionStatus) {
      LocationPermissionStatus.granted => ResultSuccess<CustomerLocationOutcome>(
        CustomerLocationGranted(_location),
      ),
      LocationPermissionStatus.denied => const ResultSuccess<CustomerLocationOutcome>(
        CustomerLocationPermissionBlocked(
          LocationPermissionStatus.denied,
          message:
              'Location permission was denied. Allow access or enter coordinates manually.',
        ),
      ),
      LocationPermissionStatus.permanentlyDenied =>
        const ResultSuccess<CustomerLocationOutcome>(
          CustomerLocationPermissionBlocked(
            LocationPermissionStatus.permanentlyDenied,
            message:
                'Location permission is permanently denied. Enable it in device settings or enter coordinates manually.',
          ),
        ),
      LocationPermissionStatus.serviceDisabled =>
        const ResultSuccess<CustomerLocationOutcome>(
          CustomerLocationPermissionBlocked(
            LocationPermissionStatus.serviceDisabled,
            message:
                'Location services are turned off. Enable location services or enter coordinates manually.',
          ),
        ),
    };
  }
}
