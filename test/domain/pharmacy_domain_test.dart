import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_finder/core/error/failure.dart';
import 'package:pharma_finder/features/pharmacies/domain/entities/location.dart';
import 'package:pharma_finder/features/pharmacies/domain/entities/medicine_availability_lookup.dart';
import 'package:pharma_finder/features/pharmacies/domain/entities/nearby_medicine_availability.dart';
import 'package:pharma_finder/features/pharmacies/domain/entities/opening_hours.dart';

import '../fixtures/pharmacy_fakes.dart';

void main() {
  test('location validates latitude, longitude, and finite values', () {
    expect(() => Location(latitude: -91, longitude: 0), throwsArgumentError);
    expect(() => Location(latitude: 0, longitude: 181), throwsArgumentError);
    expect(
      () => Location(latitude: double.nan, longitude: 0),
      throwsArgumentError,
    );
    expect(
      () => Location(latitude: 0, longitude: double.infinity),
      throwsArgumentError,
    );
    expect(() => LocalDate(year: 2026, month: 2, day: 30), throwsArgumentError);
  });

  test(
    'availability distinguishes available, unavailable, unknown, missing, and stale',
    () async {
      final repository = FakeMedicineAvailabilityRepository();

      final available = await repository.getAvailability(
        'medicine-1',
        'branch-1',
      );
      final unavailable = await repository.getAvailability(
        'medicine-1',
        'branch-2',
      );
      final unknown = await repository.getAvailability(
        'medicine-1',
        'branch-3',
      );
      final missing = await repository.getAvailability(
        'medicine-1',
        'branch-4',
      );
      final stale = await repository.getAvailability('medicine-2', 'branch-1');

      expect(
        (available as dynamic).value.state,
        MedicineAvailabilityLookupState.available,
      );
      expect(
        (unavailable as dynamic).value.state,
        MedicineAvailabilityLookupState.unavailable,
      );
      expect(
        (unknown as dynamic).value.state,
        MedicineAvailabilityLookupState.unknown,
      );
      expect(
        (missing as dynamic).value.state,
        MedicineAvailabilityLookupState.missing,
      );
      expect((missing as dynamic).value.record, isNull);
      expect(
        (stale as dynamic).value.state,
        MedicineAvailabilityLookupState.stale,
      );
      expect((unknown as dynamic).value.record, isNotNull);

      final notFound = await repository.getAvailability(
        'medicine-missing',
        'branch-1',
      );
      expect((notFound as dynamic).failure.category, FailureCategory.notFound);
    },
  );

  test('nearby query validates radius and page size', () {
    final location = Location(latitude: 30, longitude: 31);

    expect(
      () => NearbyMedicineAvailabilityQuery(
        medicineId: 'medicine-1',
        customerLocation: location,
        radiusMeters: 0,
        pageSize: 10,
      ),
      throwsArgumentError,
    );
    expect(
      () => NearbyMedicineAvailabilityQuery(
        medicineId: 'medicine-1',
        customerLocation: location,
        radiusMeters: 1000,
        pageSize: 0,
      ),
      throwsArgumentError,
    );
  });

  test(
    'nearby results are ordered by distance without branch lookups',
    () async {
      final repository = FakeMedicineAvailabilityRepository();
      final result = await repository.findNearbyMedicineAvailability(
        NearbyMedicineAvailabilityQuery(
          medicineId: 'medicine-1',
          customerLocation: Location(latitude: 30.0444, longitude: 31.2357),
          radiusMeters: 10000,
          pageSize: 10,
        ),
      );
      final page = (result as dynamic).value;

      expect(page.items, isNotEmpty);
      expect(page.items.first.branch.id, 'branch-1');
      for (var index = 1; index < page.items.length; index++) {
        expect(
          page.items[index].distanceMeters,
          greaterThanOrEqualTo(page.items[index - 1].distanceMeters),
        );
      }
    },
  );
}
