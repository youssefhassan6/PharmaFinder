import '../../../../core/error/result.dart';
import '../repositories/customer_location_service.dart';

/// Resolves the customer's current location through [CustomerLocationService].
final class GetCustomerLocationUseCase {
  const GetCustomerLocationUseCase(this._locationService);

  final CustomerLocationService _locationService;

  Future<Result<CustomerLocationOutcome>> call({
    bool requestPermission = true,
  }) {
    return _locationService.getCurrentLocation(
      requestPermission: requestPermission,
    );
  }
}
