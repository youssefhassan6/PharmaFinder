import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_finder/core/error/failure.dart';
import 'package:pharma_finder/features/pharmacies/data/datasources/mock_customer_location_service.dart';
import 'package:pharma_finder/features/pharmacies/domain/entities/location.dart';
import 'package:pharma_finder/features/pharmacies/domain/repositories/customer_location_service.dart';
import 'package:pharma_finder/features/pharmacies/domain/usecases/get_customer_location_use_case.dart';

void main() {
  test('MockCustomerLocationService returns granted, blocked, and failure states', () async {
    final service = MockCustomerLocationService(
      location: Location(latitude: 30.07, longitude: 31.25),
    );
    final useCase = GetCustomerLocationUseCase(service);

    final granted = await useCase();
    final grantedOutcome = (granted as dynamic).value as CustomerLocationGranted;
    expect(grantedOutcome.location.latitude, 30.07);
    expect(grantedOutcome.location.longitude, 31.25);

    service.configureScenario(
      permissionStatus: LocationPermissionStatus.denied,
    );
    final denied = await useCase();
    final deniedOutcome =
        (denied as dynamic).value as CustomerLocationPermissionBlocked;
    expect(deniedOutcome.status, LocationPermissionStatus.denied);

    service.configureScenario(
      permissionStatus: LocationPermissionStatus.permanentlyDenied,
    );
    final permanentlyDenied = await useCase();
    expect(
      ((permanentlyDenied as dynamic).value
              as CustomerLocationPermissionBlocked)
          .status,
      LocationPermissionStatus.permanentlyDenied,
    );

    service.configureScenario(
      permissionStatus: LocationPermissionStatus.serviceDisabled,
    );
    final disabled = await useCase();
    expect(
      ((disabled as dynamic).value as CustomerLocationPermissionBlocked)
          .status,
      LocationPermissionStatus.serviceDisabled,
    );

    service.configureScenario(
      simulatedFailure: const Failure(
        'Location provider timed out.',
        category: FailureCategory.serviceUnavailable,
      ),
    );
    final failed = await useCase();
    expect(
      (failed as dynamic).failure.category,
      FailureCategory.serviceUnavailable,
    );
  });
}
