import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_finder/core/error/failure.dart';
import 'package:pharma_finder/core/error/result.dart';
import 'package:pharma_finder/features/pharmacies/data/datasources/medicine_availability_local_data_source.dart';
import 'package:pharma_finder/features/pharmacies/data/datasources/pharmacy_local_data_source.dart';
import 'package:pharma_finder/features/pharmacies/data/datasources/pharmacy_mock_seed_data.dart';
import 'package:pharma_finder/features/pharmacies/data/repositories/medicine_availability_repository_impl.dart';
import 'package:pharma_finder/features/pharmacies/domain/entities/location.dart';
import 'package:pharma_finder/features/pharmacies/domain/entities/medicine_availability_lookup.dart';
import 'package:pharma_finder/features/pharmacies/domain/entities/nearby_medicine_availability.dart';

void main() {
  late MedicineAvailabilityRepositoryImpl repository;

  setUp(() {
    repository = MedicineAvailabilityRepositoryImpl(
      availabilityDataSource: MockMedicineAvailabilityLocalDataSource(),
      pharmacyDataSource: MockPharmacyLocalDataSource(),
      clock: () => defaultPharmacyMockNow,
    );
  });

  test('getAvailability distinguishes all five lookup states and notFound', () async {
    final available = await repository.getAvailability('medicine-1', 'branch-1');
    final unavailable = await repository.getAvailability('medicine-1', 'branch-2');
    final unknown = await repository.getAvailability('medicine-1', 'branch-3');
    final missing = await repository.getAvailability('medicine-1', 'branch-4');
    final stale = await repository.getAvailability('medicine-1', 'branch-5');

    expect(
      ((available as dynamic).value as MedicineAvailabilityLookup).state,
      MedicineAvailabilityLookupState.available,
    );
    expect(
      ((unavailable as dynamic).value as MedicineAvailabilityLookup).state,
      MedicineAvailabilityLookupState.unavailable,
    );
    expect(
      ((unknown as dynamic).value as MedicineAvailabilityLookup).state,
      MedicineAvailabilityLookupState.unknown,
    );
    final missingLookup = (missing as dynamic).value as MedicineAvailabilityLookup;
    expect(missingLookup.state, MedicineAvailabilityLookupState.missing);
    expect(missingLookup.record, isNull);
    expect(
      ((stale as dynamic).value as MedicineAvailabilityLookup).state,
      MedicineAvailabilityLookupState.stale,
    );

    final missingMedicine = await repository.getAvailability(
      'medicine-unknown',
      'branch-1',
    );
    expect(
      (missingMedicine as dynamic).failure.category,
      FailureCategory.notFound,
    );

    final missingBranch = await repository.getAvailability(
      'medicine-1',
      'branch-unknown',
    );
    expect((missingBranch as dynamic).failure.category, FailureCategory.notFound);
  });

  test('optional fallbackFreshnessThreshold applies only when validUntil is absent', () async {
    final withThreshold = MedicineAvailabilityRepositoryImpl(
      availabilityDataSource: MockMedicineAvailabilityLocalDataSource(),
      pharmacyDataSource: MockPharmacyLocalDataSource(),
      clock: () => defaultPharmacyMockNow,
      fallbackFreshnessThreshold: const Duration(minutes: 10),
    );

    // medicine-3 at branch-1 has observedAt = now - 20m and validUntil = null.
    final staleResult = await withThreshold.getAvailability(
      'medicine-3',
      'branch-1',
    );
    expect(
      ((staleResult as dynamic).value as MedicineAvailabilityLookup).state,
      MedicineAvailabilityLookupState.stale,
    );

    // Without a configured threshold, no unagreed policy is assumed.
    final withoutThresholdResult = await repository.getAvailability(
      'medicine-3',
      'branch-1',
    );
    expect(
      ((withoutThresholdResult as dynamic).value as MedicineAvailabilityLookup).state,
      MedicineAvailabilityLookupState.available,
    );
  });

  test('listAvailability returns lookups in requested branch order', () async {
    final result = await repository.listAvailability('medicine-1', <String>[
      'branch-4',
      'branch-1',
    ]);
    final items = (result as dynamic).value as List<MedicineAvailabilityLookup>;

    expect(items.length, 2);
    expect(items[0].pharmacyBranchId, 'branch-4');
    expect(items[0].state, MedicineAvailabilityLookupState.missing);
    expect(items[1].pharmacyBranchId, 'branch-1');
    expect(items[1].state, MedicineAvailabilityLookupState.available);
  });

  test(
    'findNearbyMedicineAvailability filters inactive branches, sorts by distance, and paginates',
    () async {
      final page1Result = await repository.findNearbyMedicineAvailability(
        NearbyMedicineAvailabilityQuery(
          medicineId: 'medicine-1',
          customerLocation: Location(latitude: 30.0444, longitude: 31.2357),
          radiusMeters: 25000,
          pageSize: 2,
        ),
      );
      final page1 =
          (page1Result as dynamic).value as Page<NearbyMedicineAvailabilityResult>;

      expect(page1.items.length, 2);
      expect(page1.items.first.branch.id, 'branch-1');
      expect(page1.nextCursor, isNotNull);

      final page2Result = await repository.findNearbyMedicineAvailability(
        NearbyMedicineAvailabilityQuery(
          medicineId: 'medicine-1',
          customerLocation: Location(latitude: 30.0444, longitude: 31.2357),
          radiusMeters: 25000,
          pageCursor: page1.nextCursor,
          pageSize: 10,
        ),
      );
      final page2 =
          (page2Result as dynamic).value as Page<NearbyMedicineAvailabilityResult>;

      final allIds = <String>[
        ...page1.items.map((item) => item.branch.id),
        ...page2.items.map((item) => item.branch.id),
      ];
      // branch-6 and branch-7 are inactive and must not be returned.
      expect(allIds, isNot(contains('branch-6')));
      expect(allIds, isNot(contains('branch-7')));
      expect(allIds.length, 5);
    },
  );

  test('findNearbyMedicineAvailability rejects invalid cursor', () async {
    final result = await repository.findNearbyMedicineAvailability(
      NearbyMedicineAvailabilityQuery(
        medicineId: 'medicine-1',
        customerLocation: Location(latitude: 30.0444, longitude: 31.2357),
        radiusMeters: 5000,
        pageCursor: 'invalid-cursor',
        pageSize: 5,
      ),
    );
    expect((result as dynamic).failure.category, FailureCategory.validation);
  });
}
