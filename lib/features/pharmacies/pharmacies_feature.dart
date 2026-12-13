import 'package:get_it/get_it.dart';

import 'data/datasources/medicine_availability_local_data_source.dart';
import 'data/datasources/mock_customer_location_service.dart';
import 'data/datasources/pharmacy_local_data_source.dart';
import 'data/repositories/medicine_availability_repository_impl.dart';
import 'data/repositories/pharmacy_repository_impl.dart';
import 'domain/repositories/customer_location_service.dart';
import 'domain/repositories/medicine_availability_repository.dart';
import 'domain/repositories/pharmacy_repository.dart';
import 'domain/usecases/find_nearby_medicine_availability_use_case.dart';
import 'domain/usecases/get_branch_detail_use_case.dart';
import 'domain/usecases/get_customer_location_use_case.dart';
import 'domain/usecases/get_medicine_availability_use_case.dart';
import 'domain/usecases/get_pharmacy_detail_use_case.dart';
import 'domain/usecases/list_branches_use_case.dart';
import 'domain/usecases/list_pharmacies_use_case.dart';

export 'domain/entities/location.dart';
export 'domain/entities/medicine_availability.dart';
export 'domain/entities/medicine_availability_lookup.dart';
export 'domain/entities/nearby_medicine_availability.dart';
export 'domain/entities/opening_hours.dart';
export 'domain/entities/pharmacy.dart';
export 'domain/entities/pharmacy_branch.dart';
export 'domain/entities/pharmacy_filters.dart';
export 'domain/repositories/customer_location_service.dart';
export 'domain/repositories/medicine_availability_repository.dart';
export 'domain/repositories/pharmacy_repository.dart';
export 'domain/usecases/find_nearby_medicine_availability_use_case.dart';
export 'domain/usecases/get_branch_detail_use_case.dart';
export 'domain/usecases/get_customer_location_use_case.dart';
export 'domain/usecases/get_medicine_availability_use_case.dart';
export 'domain/usecases/get_pharmacy_detail_use_case.dart';
export 'domain/usecases/list_branches_use_case.dart';
export 'domain/usecases/list_pharmacies_use_case.dart';
export 'presentation/cubit/branch_detail_cubit.dart';
export 'presentation/cubit/branch_detail_state.dart';
export 'presentation/cubit/nearby_availability_cubit.dart';
export 'presentation/cubit/nearby_availability_state.dart';
export 'presentation/cubit/pharmacy_detail_cubit.dart';
export 'presentation/cubit/pharmacy_detail_state.dart';
export 'presentation/cubit/pharmacy_list_cubit.dart';
export 'presentation/cubit/pharmacy_list_state.dart';
export 'presentation/pages/branch_detail_page.dart';
export 'presentation/pages/nearby_availability_page.dart';
export 'presentation/pages/pharmacies_page.dart';
export 'presentation/pages/pharmacy_detail_page.dart';

/// Registers the pharmacies feature data sources, repositories, and use cases
/// with the shared [GetIt] container.
///
/// Call this from `core/di/injection.dart` during app composition.
void registerPharmaciesFeature(
  GetIt getIt, {
  DateTime Function()? clock,
  Duration? availabilityFallbackFreshnessThreshold,
}) {
  if (!getIt.isRegistered<PharmacyLocalDataSource>()) {
    getIt.registerLazySingleton<PharmacyLocalDataSource>(
      MockPharmacyLocalDataSource.new,
    );
  }

  if (!getIt.isRegistered<MedicineAvailabilityLocalDataSource>()) {
    getIt.registerLazySingleton<MedicineAvailabilityLocalDataSource>(
      () => MockMedicineAvailabilityLocalDataSource(now: clock?.call()),
    );
  }

  if (!getIt.isRegistered<PharmacyRepository>()) {
    getIt.registerLazySingleton<PharmacyRepository>(
      () => PharmacyRepositoryImpl(
        localDataSource: getIt<PharmacyLocalDataSource>(),
      ),
    );
  }

  if (!getIt.isRegistered<MedicineAvailabilityRepository>()) {
    getIt.registerLazySingleton<MedicineAvailabilityRepository>(
      () => MedicineAvailabilityRepositoryImpl(
        availabilityDataSource: getIt<MedicineAvailabilityLocalDataSource>(),
        pharmacyDataSource: getIt<PharmacyLocalDataSource>(),
        clock: clock,
        fallbackFreshnessThreshold: availabilityFallbackFreshnessThreshold,
      ),
    );
  }

  if (!getIt.isRegistered<ListPharmaciesUseCase>()) {
    getIt.registerFactory<ListPharmaciesUseCase>(
      () => ListPharmaciesUseCase(getIt<PharmacyRepository>()),
    );
  }

  if (!getIt.isRegistered<ListBranchesUseCase>()) {
    getIt.registerFactory<ListBranchesUseCase>(
      () => ListBranchesUseCase(getIt<PharmacyRepository>()),
    );
  }

  if (!getIt.isRegistered<GetPharmacyDetailUseCase>()) {
    getIt.registerFactory<GetPharmacyDetailUseCase>(
      () => GetPharmacyDetailUseCase(getIt<PharmacyRepository>()),
    );
  }

  if (!getIt.isRegistered<GetBranchDetailUseCase>()) {
    getIt.registerFactory<GetBranchDetailUseCase>(
      () => GetBranchDetailUseCase(
        pharmacyRepository: getIt<PharmacyRepository>(),
        availabilityRepository: getIt<MedicineAvailabilityRepository>(),
      ),
    );
  }

  if (!getIt.isRegistered<GetMedicineAvailabilityUseCase>()) {
    getIt.registerFactory<GetMedicineAvailabilityUseCase>(
      () => GetMedicineAvailabilityUseCase(
        getIt<MedicineAvailabilityRepository>(),
      ),
    );
  }

  if (!getIt.isRegistered<CustomerLocationService>()) {
    getIt.registerLazySingleton<CustomerLocationService>(
      MockCustomerLocationService.new,
    );
  }

  if (!getIt.isRegistered<GetCustomerLocationUseCase>()) {
    getIt.registerFactory<GetCustomerLocationUseCase>(
      () => GetCustomerLocationUseCase(getIt<CustomerLocationService>()),
    );
  }

  if (!getIt.isRegistered<FindNearbyMedicineAvailabilityUseCase>()) {
    getIt.registerFactory<FindNearbyMedicineAvailabilityUseCase>(
      () => FindNearbyMedicineAvailabilityUseCase(
        getIt<MedicineAvailabilityRepository>(),
      ),
    );
  }
}
