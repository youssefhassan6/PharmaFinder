import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:pharma_finder/core/error/failure.dart';
import 'package:pharma_finder/features/pharmacies/data/datasources/medicine_availability_local_data_source.dart';
import 'package:pharma_finder/features/pharmacies/data/datasources/mock_customer_location_service.dart';
import 'package:pharma_finder/features/pharmacies/data/datasources/pharmacy_local_data_source.dart';
import 'package:pharma_finder/features/pharmacies/data/repositories/medicine_availability_repository_impl.dart';
import 'package:pharma_finder/features/pharmacies/data/repositories/pharmacy_repository_impl.dart';
import 'package:pharma_finder/features/pharmacies/pharmacies_feature.dart';
import 'package:pharma_finder/shared/models/async_state.dart';

void main() {
  late PharmacyRepositoryImpl pharmacyRepository;
  late MedicineAvailabilityRepositoryImpl availabilityRepository;

  setUp(() {
    final pharmacyDataSource = MockPharmacyLocalDataSource();
    pharmacyRepository = PharmacyRepositoryImpl(
      localDataSource: pharmacyDataSource,
    );
    availabilityRepository = MedicineAvailabilityRepositoryImpl(
      availabilityDataSource: MockMedicineAvailabilityLocalDataSource(),
      pharmacyDataSource: pharmacyDataSource,
    );
  });

  test('PharmacyListCubit loads, searches, and filters active pharmacies', () async {
    final cubit = PharmacyListCubit(
      listPharmacies: ListPharmaciesUseCase(pharmacyRepository),
    );
    expect(cubit.state.status, isA<AsyncInitial<List<Pharmacy>>>());

    await cubit.loadPharmacies();
    expect(cubit.state.status, isA<AsyncSuccess<List<Pharmacy>>>());
    expect((cubit.state.status as AsyncSuccess<List<Pharmacy>>).data.length, 4);

    await cubit.toggleActiveOnly(true);
    expect((cubit.state.status as AsyncSuccess<List<Pharmacy>>).data.length, 3);

    await cubit.updateSearchQuery('Nile');
    final results = (cubit.state.status as AsyncSuccess<List<Pharmacy>>).data;
    expect(results.single.id, 'pharmacy-3');

    await cubit.close();
  });

  test('PharmacyListCubit emits AsyncFailure on repository error', () async {
    final failingRepo = PharmacyRepositoryImpl(
      localDataSource: MockPharmacyLocalDataSource(
        simulatedError: () => const PharmacyDataSourceException(
          'Service down',
          category: FailureCategory.serviceUnavailable,
        ),
      ),
    );
    final cubit = PharmacyListCubit(
      listPharmacies: ListPharmaciesUseCase(failingRepo),
    );

    await cubit.loadPharmacies();
    expect(cubit.state.status, isA<AsyncFailure<List<Pharmacy>>>());
    expect(
      (cubit.state.status as AsyncFailure<List<Pharmacy>>).failure.category,
      FailureCategory.serviceUnavailable,
    );

    await cubit.close();
  });

  test('PharmacyDetailCubit loads pharmacy and filters branches locally', () async {
    final cubit = PharmacyDetailCubit(
      getPharmacyDetail: GetPharmacyDetailUseCase(pharmacyRepository),
    );

    await cubit.load('pharmacy-3');
    expect(cubit.state.status, isA<AsyncSuccess<PharmacyDetail>>());
    expect(cubit.state.filteredBranches.length, 2);

    cubit.toggleActiveBranchesOnly(true);
    expect(cubit.state.filteredBranches.length, 1);
    expect(cubit.state.filteredBranches.single.id, 'branch-5');

    cubit.updateBranchQuery('Zamalek');
    expect(cubit.state.filteredBranches, isEmpty);

    await cubit.close();
  });

  test('BranchDetailCubit loads branch and checks medicine availability', () async {
    final cubit = BranchDetailCubit(
      getBranchDetail: GetBranchDetailUseCase(
        pharmacyRepository: pharmacyRepository,
        availabilityRepository: availabilityRepository,
      ),
      getMedicineAvailability: GetMedicineAvailabilityUseCase(
        availabilityRepository,
      ),
    );

    await cubit.load(pharmacyBranchId: 'branch-1', expectedPharmacyId: 'pharmacy-1');
    expect(cubit.state.status, isA<AsyncSuccess<BranchDetail>>());
    expect(cubit.state.availabilityLookupStatus, isNull);

    await cubit.checkMedicineAvailability('medicine-2');
    expect(
      cubit.state.availabilityLookupStatus,
      isA<AsyncSuccess<MedicineAvailabilityLookup>>(),
    );
    final lookup =
        (cubit.state.availabilityLookupStatus
                as AsyncSuccess<MedicineAvailabilityLookup>)
            .data;
    expect(lookup.state, MedicineAvailabilityLookupState.stale);

    cubit.clearMedicineAvailability();
    expect(cubit.state.availabilityLookupStatus, isNull);

    await cubit.close();
  });

  test('NearbyAvailabilityCubit paginates results and preserves items on loadMore failure', () async {
    var shouldFailLoadMore = false;
    final conditionalAvailabilityRepo = MedicineAvailabilityRepositoryImpl(
      availabilityDataSource: MockMedicineAvailabilityLocalDataSource(
        simulatedError: () => shouldFailLoadMore
            ? const PharmacyDataSourceException(
                'Temporary network error',
                category: FailureCategory.network,
              )
            : null,
      ),
      pharmacyDataSource: MockPharmacyLocalDataSource(),
    );

    final cubit = NearbyAvailabilityCubit(
      findNearbyAvailability: FindNearbyMedicineAvailabilityUseCase(
        conditionalAvailabilityRepo,
      ),
      initialRadiusMeters: 25000,
      pageSize: 2,
    );

    await cubit.search(medicineId: 'medicine-1');
    final firstPage =
        (cubit.state.status
                as AsyncSuccess<List<NearbyMedicineAvailabilityResult>>)
            .data;
    expect(firstPage.length, 2);
    expect(cubit.state.canLoadMore, isTrue);

    shouldFailLoadMore = true;
    await cubit.loadMore();
    expect(cubit.state.loadMoreFailure?.category, FailureCategory.network);
    expect(
      (cubit.state.status
              as AsyncSuccess<List<NearbyMedicineAvailabilityResult>>)
          .data
          .length,
      2,
    );

    shouldFailLoadMore = false;
    await cubit.loadMore();
    expect(cubit.state.loadMoreFailure, isNull);
    expect(
      (cubit.state.status
              as AsyncSuccess<List<NearbyMedicineAvailabilityResult>>)
          .data
          .length,
      4,
    );

    await cubit.close();
  });

  test('NearbyAvailabilityCubit handles location permission, error, and granted resolution', () async {
    final locationService = MockCustomerLocationService(
      location: Location(latitude: 30.0700, longitude: 31.2500),
      permissionStatus: LocationPermissionStatus.denied,
    );
    final cubit = NearbyAvailabilityCubit(
      findNearbyAvailability: FindNearbyMedicineAvailabilityUseCase(
        availabilityRepository,
      ),
      getCustomerLocation: GetCustomerLocationUseCase(locationService),
      initialRadiusMeters: 25000,
    );

    await cubit.resolveDeviceLocationAndSearch(medicineId: 'medicine-1');
    expect(
      cubit.state.locationStatus,
      isA<AsyncSuccess<CustomerLocationOutcome>>(),
    );
    final blocked =
        (cubit.state.locationStatus as AsyncSuccess<CustomerLocationOutcome>)
                .data
            as CustomerLocationPermissionBlocked;
    expect(blocked.status, LocationPermissionStatus.denied);

    locationService.configureScenario(
      simulatedFailure: const Failure(
        'Location provider error.',
        category: FailureCategory.serviceUnavailable,
      ),
    );
    await cubit.resolveDeviceLocationAndSearch(medicineId: 'medicine-1');
    expect(
      cubit.state.locationStatus,
      isA<AsyncFailure<CustomerLocationOutcome>>(),
    );

    locationService.configureScenario(
      clearFailure: true,
      permissionStatus: LocationPermissionStatus.granted,
    );
    await cubit.resolveDeviceLocationAndSearch(medicineId: 'medicine-1');
    expect(cubit.state.latitude, 30.0700);
    expect(cubit.state.longitude, 31.2500);
    final results =
        (cubit.state.status
                as AsyncSuccess<List<NearbyMedicineAvailabilityResult>>)
            .data;
    expect(results.first.branch.id, 'branch-3');

    await cubit.close();
  });

  test('registerPharmaciesFeature registers all feature contracts in GetIt', () async {
    final container = GetIt.asNewInstance();
    registerPharmaciesFeature(container);

    expect(container.isRegistered<PharmacyRepository>(), isTrue);
    expect(container.isRegistered<MedicineAvailabilityRepository>(), isTrue);
    expect(container.isRegistered<CustomerLocationService>(), isTrue);
    expect(container.isRegistered<GetCustomerLocationUseCase>(), isTrue);
    expect(container.isRegistered<ListPharmaciesUseCase>(), isTrue);
    expect(container.isRegistered<ListBranchesUseCase>(), isTrue);
    expect(container.isRegistered<GetPharmacyDetailUseCase>(), isTrue);
    expect(container.isRegistered<GetBranchDetailUseCase>(), isTrue);
    expect(container.isRegistered<GetMedicineAvailabilityUseCase>(), isTrue);
    expect(
      container.isRegistered<FindNearbyMedicineAvailabilityUseCase>(),
      isTrue,
    );

    await container.reset();
  });
}
