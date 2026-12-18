import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_finder/features/pharmacies/data/models/location_model.dart';
import 'package:pharma_finder/features/pharmacies/data/models/medicine_availability_model.dart';
import 'package:pharma_finder/features/pharmacies/data/models/opening_hours_model.dart';
import 'package:pharma_finder/features/pharmacies/data/models/pharmacy_branch_model.dart';
import 'package:pharma_finder/features/pharmacies/data/models/pharmacy_model.dart';
import 'package:pharma_finder/features/pharmacies/domain/entities/medicine_availability.dart';
import 'package:pharma_finder/features/pharmacies/domain/entities/opening_hours.dart';

void main() {
  test('LocationModel round-trips JSON to Location entity', () {
    const json = <String, Object?>{'latitude': 30.0444, 'longitude': 31.2357};
    final model = LocationModel.fromJson(json);
    final entity = model.toEntity();

    expect(entity.latitude, 30.0444);
    expect(entity.longitude, 31.2357);
    expect(LocationModel.fromEntity(entity).toJson(), json);
  });

  test('PharmacyModel round-trips JSON with optional description', () {
    const json = <String, Object?>{
      'id': 'pharmacy-1',
      'displayName': 'Central Pharmacy',
      'description': '24-hour network',
      'isActive': true,
    };
    final entity = PharmacyModel.fromJson(json).toEntity();

    expect(entity.id, 'pharmacy-1');
    expect(entity.displayName, 'Central Pharmacy');
    expect(entity.description, '24-hour network');
    expect(entity.isActive, isTrue);
    expect(PharmacyModel.fromEntity(entity).toJson(), json);
  });

  test('OpeningHoursModel round-trips weekly periods and special days', () {
    const json = <String, Object?>{
      'timezone': 'Africa/Cairo',
      'weeklyPeriods': <String, Object?>{
        'monday': <Map<String, Object?>>[
          <String, Object?>{'opensAt': '08:00', 'closesAt': '20:00'},
        ],
        'sunday': <Map<String, Object?>>[],
      },
      'specialDays': <Map<String, Object?>>[
        <String, Object?>{
          'date': '2026-01-01',
          'label': 'Holiday',
          'periods': <Map<String, Object?>>[],
        },
      ],
    };

    final entity = OpeningHoursModel.fromJson(json).toEntity();
    expect(entity.timezone, 'Africa/Cairo');
    expect(entity.weeklyPeriods[Weekday.monday]!.single.opensAt.hour, 8);
    expect(entity.weeklyPeriods[Weekday.sunday], isEmpty);
    expect(entity.specialDays.single.label, 'Holiday');
    expect(entity.specialDays.single.periods, isEmpty);
    expect(OpeningHoursModel.fromEntity(entity).toJson(), json);
  });

  test('PharmacyBranchModel round-trips JSON with nested location and schedule', () {
    const json = <String, Object?>{
      'id': 'branch-1',
      'pharmacyId': 'pharmacy-1',
      'displayName': 'Central Downtown',
      'location': <String, Object?>{'latitude': 30.0444, 'longitude': 31.2357},
      'addressLabel': '14 Tahrir Square',
      'phoneNumber': '+20 2 2574 1100',
      'isActive': true,
    };

    final entity = PharmacyBranchModel.fromJson(json).toEntity();
    expect(entity.id, 'branch-1');
    expect(entity.pharmacyId, 'pharmacy-1');
    expect(entity.phoneNumber, '+20 2 2574 1100');
    expect(entity.openingHours, isNull);
    expect(PharmacyBranchModel.fromEntity(entity).toJson(), json);
  });

  test('MedicineAvailabilityModel normalizes offset timestamps to UTC', () {
    final model = MedicineAvailabilityModel.fromJson(const <String, Object?>{
      'medicineId': 'medicine-1',
      'pharmacyBranchId': 'branch-1',
      'status': 'available',
      'observedAt': '2026-01-01T14:00:00+02:00',
      'validUntil': '2026-01-01T13:00:00Z',
    });

    final entity = model.toEntity();
    expect(entity.status, MedicineAvailabilityStatus.available);
    expect(entity.observedAt.isUtc, isTrue);
    expect(entity.observedAt, DateTime.utc(2026, 1, 1, 12));
    expect(entity.validUntil!.isUtc, isTrue);
  });

  test('MedicineAvailabilityModel rejects naive timezone-less timestamps', () {
    expect(
      () => MedicineAvailabilityModel.fromJson(const <String, Object?>{
        'medicineId': 'medicine-1',
        'pharmacyBranchId': 'branch-1',
        'status': 'available',
        'observedAt': '2026-01-01T12:00:00',
      }),
      throwsFormatException,
    );
  });
}
