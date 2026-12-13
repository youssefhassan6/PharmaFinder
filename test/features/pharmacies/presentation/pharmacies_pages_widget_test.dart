import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_finder/core/error/failure.dart';
import 'package:pharma_finder/core/error/result.dart';
import 'package:pharma_finder/core/theme/app_theme.dart';
import 'package:pharma_finder/features/pharmacies/data/datasources/medicine_availability_local_data_source.dart';
import 'package:pharma_finder/features/pharmacies/data/datasources/mock_customer_location_service.dart';
import 'package:pharma_finder/features/pharmacies/data/datasources/pharmacy_local_data_source.dart';
import 'package:pharma_finder/features/pharmacies/data/repositories/medicine_availability_repository_impl.dart';
import 'package:pharma_finder/features/pharmacies/data/repositories/pharmacy_repository_impl.dart';
import 'package:pharma_finder/features/pharmacies/pharmacies_feature.dart';

Widget _wrapWithApp(Widget child) {
  return MaterialApp(theme: AppTheme.light, home: child);
}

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

  testWidgets('PharmaciesPage renders directory, search, empty state, and tap callback', (
    tester,
  ) async {
    String? tappedPharmacyId;

    await tester.pumpWidget(
      _wrapWithApp(
        PharmaciesPage(
          listPharmaciesUseCase: ListPharmaciesUseCase(pharmacyRepository),
          onPharmacySelected: (id) => tappedPharmacyId = id,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Central Pharmacy'), findsOneWidget);
    expect(find.text('Harbor Pharmacy'), findsOneWidget);

    await tester.tap(find.text('Active only'));
    await tester.pumpAndSettle();
    expect(find.text('Harbor Pharmacy'), findsNothing);

    await tester.enterText(find.byType(TextField), 'Nonexistent');
    await tester.pumpAndSettle();
    expect(find.text('No pharmacies found'), findsOneWidget);

    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(find.text('Central Pharmacy'), findsOneWidget);

    await tester.tap(find.text('Central Pharmacy'));
    expect(tappedPharmacyId, 'pharmacy-1');
  });

  testWidgets('PharmaciesPage renders error state and recovers on retry', (
    tester,
  ) async {
    var shouldFail = true;
    final repo = PharmacyRepositoryImpl(
      localDataSource: MockPharmacyLocalDataSource(
        simulatedError: () => shouldFail
            ? const PharmacyDataSourceException(
                'Unable to reach pharmacy catalog.',
                category: FailureCategory.network,
              )
            : null,
      ),
    );

    await tester.pumpWidget(
      _wrapWithApp(
        PharmaciesPage(listPharmaciesUseCase: ListPharmaciesUseCase(repo)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Connection issue'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);

    shouldFail = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Central Pharmacy'), findsOneWidget);
  });

  testWidgets('PharmaciesPage adapts cleanly to wide and narrow viewports', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1024, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      _wrapWithApp(
        PharmaciesPage(
          listPharmaciesUseCase: ListPharmaciesUseCase(pharmacyRepository),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Central Pharmacy'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.binding.setSurfaceSize(const Size(360, 720));
    await tester.pumpAndSettle();
    expect(find.text('Central Pharmacy'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('PharmacyDetailPage shows branches and handles branch selection', (
    tester,
  ) async {
    String? selectedBranchId;

    await tester.pumpWidget(
      _wrapWithApp(
        PharmacyDetailPage(
          pharmacyId: 'pharmacy-1',
          getPharmacyDetailUseCase: GetPharmacyDetailUseCase(
            pharmacyRepository,
          ),
          onBranchSelected: (_, branchId) => selectedBranchId = branchId,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Central Pharmacy'), findsOneWidget);
    expect(find.text('Central Downtown'), findsOneWidget);
    expect(find.text('Central East'), findsOneWidget);

    await tester.tap(find.text('Central Downtown'));
    expect(selectedBranchId, 'branch-1');
  });

  testWidgets(
    'BranchDetailPage shows schedule, timezone, and distinguishes stale vs available availability',
    (tester) async {
      String? reservedPair;

      // Available branch-1 for medicine-1
      await tester.pumpWidget(
        _wrapWithApp(
          BranchDetailPage(
            pharmacyId: 'pharmacy-1',
            pharmacyBranchId: 'branch-1',
            medicineId: 'medicine-1',
            getBranchDetailUseCase: GetBranchDetailUseCase(
              pharmacyRepository: pharmacyRepository,
              availabilityRepository: availabilityRepository,
            ),
            getMedicineAvailabilityUseCase: GetMedicineAvailabilityUseCase(
              availabilityRepository,
            ),
            onReservePressed: (medId, branchId) =>
                reservedPair = '$medId::$branchId',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Central Downtown'), findsOneWidget);
      expect(find.text('Schedule timezone: Africa/Cairo'), findsOneWidget);
      expect(find.text('Available (advisory)'), findsOneWidget);
      expect(find.text('Reserve at this branch'), findsOneWidget);

      await tester.tap(find.text('Reserve at this branch'));
      expect(reservedPair, 'medicine-1::branch-1');

      // Stale branch-1 for medicine-2 must NOT expose Reserve button or confirm stock.
      await tester.pumpWidget(
        _wrapWithApp(
          BranchDetailPage(
            pharmacyId: 'pharmacy-1',
            pharmacyBranchId: 'branch-1',
            medicineId: 'medicine-2',
            getBranchDetailUseCase: GetBranchDetailUseCase(
              pharmacyRepository: pharmacyRepository,
              availabilityRepository: availabilityRepository,
            ),
            getMedicineAvailabilityUseCase: GetMedicineAvailabilityUseCase(
              availabilityRepository,
            ),
            onReservePressed: (_, _) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Outdated (stale)'), findsOneWidget);
      expect(find.text('Reserve at this branch'), findsNothing);
    },
  );

  testWidgets('NearbyAvailabilityPage renders ordered results, radius chips, and pagination', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapWithApp(
        NearbyAvailabilityPage(
          medicineId: 'medicine-1',
          initialRadiusMeters: 25000,
          pageSize: 2,
          findNearbyUseCase: FindNearbyMedicineAvailabilityUseCase(
            availabilityRepository,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Central Downtown'), findsOneWidget);
    expect(find.text('Central East'), findsOneWidget);
    expect(find.text('Available (advisory)'), findsOneWidget);
    expect(find.text('Unavailable'), findsOneWidget);
    expect(find.text('Load more branches'), findsOneWidget);

    await tester.tap(find.text('Load more branches'));
    await tester.pumpAndSettle();
    expect(find.text('North Main'), findsOneWidget);
  });

  testWidgets(
    'NearbyAvailabilityPage renders location loading, permission blocked, error, and manual fallback states',
    (tester) async {
      final delayedService = _DelayedLocationService();

      await tester.pumpWidget(
        _wrapWithApp(
          NearbyAvailabilityPage(
            medicineId: 'medicine-1',
            resolveDeviceLocationOnInit: true,
            findNearbyUseCase: FindNearbyMedicineAvailabilityUseCase(
              availabilityRepository,
            ),
            getCustomerLocationUseCase: GetCustomerLocationUseCase(
              delayedService,
            ),
          ),
        ),
      );
      await tester.pump();
      expect(
        find.text('Checking location access and coordinates...'),
        findsOneWidget,
      );

      delayedService.complete(
        const ResultSuccess<CustomerLocationOutcome>(
          CustomerLocationPermissionBlocked(
            LocationPermissionStatus.denied,
            message: 'Permission denied in test.',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Location permission needed'), findsWidgets);
      expect(find.text('Enter coordinates manually'), findsOneWidget);

      // Switch to a failure state via MockCustomerLocationService
      final mockService = MockCustomerLocationService(
        simulatedFailure: const Failure(
          'Location service unavailable.',
          category: FailureCategory.serviceUnavailable,
        ),
      );

      await tester.pumpWidget(
        _wrapWithApp(
          NearbyAvailabilityPage(
            key: const ValueKey<String>('error-location-page'),
            medicineId: 'medicine-1',
            resolveDeviceLocationOnInit: true,
            findNearbyUseCase: FindNearbyMedicineAvailabilityUseCase(
              availabilityRepository,
            ),
            getCustomerLocationUseCase: GetCustomerLocationUseCase(mockService),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Service unavailable'), findsOneWidget);
      expect(find.text('Location service unavailable.'), findsOneWidget);

      // Grant permission and tap Try again -> loads nearest branch first
      mockService.configureScenario(
        clearFailure: true,
        permissionStatus: LocationPermissionStatus.granted,
        location: Location(latitude: 30.0700, longitude: 31.2500),
      );
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(find.text('North Main'), findsOneWidget);
    },
  );
}

final class _DelayedLocationService implements CustomerLocationService {
  final Completer<Result<CustomerLocationOutcome>> _completer =
      Completer<Result<CustomerLocationOutcome>>();

  void complete(Result<CustomerLocationOutcome> result) {
    _completer.complete(result);
  }

  @override
  Future<Result<CustomerLocationOutcome>> getCurrentLocation({
    bool requestPermission = true,
  }) => _completer.future;
}
