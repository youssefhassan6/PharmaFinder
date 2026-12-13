import 'dart:math' as math;

import 'package:pharma_finder/core/error/failure.dart';
import 'package:pharma_finder/core/error/result.dart';
import 'package:pharma_finder/features/pharmacies/domain/entities/location.dart';
import 'package:pharma_finder/features/pharmacies/domain/entities/medicine_availability.dart';
import 'package:pharma_finder/features/pharmacies/domain/entities/medicine_availability_lookup.dart';
import 'package:pharma_finder/features/pharmacies/domain/entities/nearby_medicine_availability.dart';
import 'package:pharma_finder/features/pharmacies/domain/entities/pharmacy.dart';
import 'package:pharma_finder/features/pharmacies/domain/entities/pharmacy_branch.dart';
import 'package:pharma_finder/features/pharmacies/domain/entities/pharmacy_filters.dart';
import 'package:pharma_finder/features/pharmacies/domain/repositories/medicine_availability_repository.dart';
import 'package:pharma_finder/features/pharmacies/domain/repositories/pharmacy_repository.dart';

final pharmacyFixtureNow = DateTime.utc(2026, 1, 1, 12);

List<Pharmacy> buildPharmacyFixtures() => <Pharmacy>[
  Pharmacy(id: 'pharmacy-1', displayName: 'Central Pharmacy', isActive: true),
  Pharmacy(id: 'pharmacy-2', displayName: 'North Pharmacy', isActive: true),
];

List<PharmacyBranch> buildBranchFixtures() => <PharmacyBranch>[
  PharmacyBranch(
    id: 'branch-1',
    pharmacyId: 'pharmacy-1',
    displayName: 'Central Downtown',
    location: Location(latitude: 30.0444, longitude: 31.2357),
    addressLabel: 'Downtown',
    isActive: true,
  ),
  PharmacyBranch(
    id: 'branch-2',
    pharmacyId: 'pharmacy-1',
    displayName: 'Central East',
    location: Location(latitude: 30.0500, longitude: 31.2400),
    addressLabel: 'East district',
    isActive: true,
  ),
  PharmacyBranch(
    id: 'branch-3',
    pharmacyId: 'pharmacy-2',
    displayName: 'North Main',
    location: Location(latitude: 30.0700, longitude: 31.2500),
    addressLabel: 'North district',
    isActive: true,
  ),
  PharmacyBranch(
    id: 'branch-4',
    pharmacyId: 'pharmacy-2',
    displayName: 'North West',
    location: Location(latitude: 30.1000, longitude: 31.2800),
    addressLabel: 'Northwest district',
    isActive: true,
  ),
];

List<MedicineAvailability> buildAvailabilityFixtures() =>
    <MedicineAvailability>[
      MedicineAvailability(
        medicineId: 'medicine-1',
        pharmacyBranchId: 'branch-1',
        status: MedicineAvailabilityStatus.available,
        observedAt: pharmacyFixtureNow,
        validUntil: pharmacyFixtureNow.add(const Duration(hours: 1)),
      ),
      MedicineAvailability(
        medicineId: 'medicine-1',
        pharmacyBranchId: 'branch-2',
        status: MedicineAvailabilityStatus.unavailable,
        observedAt: pharmacyFixtureNow,
        validUntil: pharmacyFixtureNow.add(const Duration(hours: 1)),
      ),
      MedicineAvailability(
        medicineId: 'medicine-1',
        pharmacyBranchId: 'branch-3',
        status: MedicineAvailabilityStatus.unknown,
        observedAt: pharmacyFixtureNow,
        validUntil: pharmacyFixtureNow.add(const Duration(hours: 1)),
      ),
      MedicineAvailability(
        medicineId: 'medicine-2',
        pharmacyBranchId: 'branch-1',
        status: MedicineAvailabilityStatus.available,
        observedAt: pharmacyFixtureNow.subtract(const Duration(hours: 2)),
        validUntil: pharmacyFixtureNow.subtract(const Duration(hours: 1)),
      ),
    ];

class FakePharmacyRepository implements PharmacyRepository {
  FakePharmacyRepository({
    List<Pharmacy>? pharmacies,
    List<PharmacyBranch>? branches,
  }) : _pharmacies = List<Pharmacy>.unmodifiable(
         pharmacies ?? buildPharmacyFixtures(),
       ),
       _branches = List<PharmacyBranch>.unmodifiable(
         branches ?? buildBranchFixtures(),
       );

  final List<Pharmacy> _pharmacies;
  final List<PharmacyBranch> _branches;

  @override
  Future<Result<Pharmacy>> getPharmacy(String pharmacyId) async {
    for (final pharmacy in _pharmacies) {
      if (pharmacy.id == pharmacyId) return ResultSuccess(pharmacy);
    }
    return const ResultFailure(
      Failure('Pharmacy was not found.', category: FailureCategory.notFound),
    );
  }

  @override
  Future<Result<PharmacyBranch>> getBranch(String pharmacyBranchId) async {
    for (final branch in _branches) {
      if (branch.id == pharmacyBranchId) return ResultSuccess(branch);
    }
    return const ResultFailure(
      Failure('Branch was not found.', category: FailureCategory.notFound),
    );
  }

  @override
  Future<Result<List<Pharmacy>>> listPharmacies({
    PharmacyFilter? filter,
  }) async {
    return ResultSuccess(
      _filter(_pharmacies, filter?.text, (pharmacy) => pharmacy.displayName),
    );
  }

  @override
  Future<Result<List<PharmacyBranch>>> listBranches({
    BranchFilter? filter,
  }) async {
    return ResultSuccess(
      _filter(_branches, filter?.text, (branch) => branch.displayName),
    );
  }

  List<T> _filter<T>(
    Iterable<T> values,
    String? filter,
    String Function(T) text,
  ) {
    if (filter == null || filter.trim().isEmpty) return List<T>.of(values);
    final normalized = filter.toLowerCase();
    return values
        .where((value) => text(value).toLowerCase().contains(normalized))
        .toList();
  }
}

class FakeMedicineAvailabilityRepository
    implements MedicineAvailabilityRepository {
  FakeMedicineAvailabilityRepository({
    DateTime? now,
    List<PharmacyBranch>? branches,
    List<MedicineAvailability>? records,
    Set<String>? medicineIds,
  }) : now = now ?? pharmacyFixtureNow,
       _branches = List<PharmacyBranch>.unmodifiable(
         branches ?? buildBranchFixtures(),
       ),
       _records = <String, MedicineAvailability>{
         for (final record in records ?? buildAvailabilityFixtures())
           _key(record.medicineId, record.pharmacyBranchId): record,
       },
       _medicineIds = medicineIds ?? <String>{'medicine-1', 'medicine-2'};

  final DateTime now;
  final List<PharmacyBranch> _branches;
  final Map<String, MedicineAvailability> _records;
  final Set<String> _medicineIds;

  @override
  Future<Result<MedicineAvailabilityLookup>> getAvailability(
    String medicineId,
    String pharmacyBranchId,
  ) async {
    final validation = _validateIds(medicineId, pharmacyBranchId);
    if (validation != null) return ResultFailure(validation);
    return ResultSuccess(_lookup(medicineId, pharmacyBranchId));
  }

  @override
  Future<Result<List<MedicineAvailabilityLookup>>> listAvailability(
    String medicineId,
    List<String>? branchIds,
  ) async {
    if (!_medicineIds.contains(medicineId)) {
      return const ResultFailure(
        Failure('Medicine was not found.', category: FailureCategory.notFound),
      );
    }
    final ids = branchIds ?? _branches.map((branch) => branch.id).toList();
    for (final branchId in ids) {
      if (!_branches.any((branch) => branch.id == branchId)) {
        return const ResultFailure(
          Failure('Branch was not found.', category: FailureCategory.notFound),
        );
      }
    }
    return ResultSuccess(
      ids.map((branchId) => _lookup(medicineId, branchId)).toList(),
    );
  }

  @override
  Future<Result<Page<NearbyMedicineAvailabilityResult>>>
  findNearbyMedicineAvailability(NearbyMedicineAvailabilityQuery query) async {
    if (!_medicineIds.contains(query.medicineId)) {
      return const ResultFailure(
        Failure('Medicine was not found.', category: FailureCategory.notFound),
      );
    }
    final results =
        _branches
            .where((branch) => branch.isActive)
            .map((branch) {
              final distance = _distanceMeters(
                query.customerLocation,
                branch.location,
              );
              return NearbyMedicineAvailabilityResult(
                branch: branch,
                availability: _lookup(query.medicineId, branch.id),
                distanceMeters: distance,
              );
            })
            .where((result) => result.distanceMeters <= query.radiusMeters)
            .toList()
          ..sort((a, b) {
            final distanceOrder = a.distanceMeters.compareTo(b.distanceMeters);
            if (distanceOrder != 0) return distanceOrder;
            return a.branch.displayName.compareTo(b.branch.displayName);
          });

    final start = int.tryParse(query.pageCursor ?? '0') ?? 0;
    if (start < 0 || start > results.length) {
      return const ResultFailure(
        Failure('Invalid page cursor.', category: FailureCategory.validation),
      );
    }
    final end = math.min(start + query.pageSize, results.length);
    return ResultSuccess(
      Page<NearbyMedicineAvailabilityResult>(
        items: results.sublist(start, end),
        nextCursor: end < results.length ? '$end' : null,
      ),
    );
  }

  MedicineAvailabilityLookup _lookup(String medicineId, String branchId) {
    final record = _records[_key(medicineId, branchId)];
    if (record == null) {
      return MedicineAvailabilityLookup.missing(
        medicineId: medicineId,
        pharmacyBranchId: branchId,
      );
    }
    final isStale =
        record.validUntil != null && now.isAfter(record.validUntil!);
    final state = isStale
        ? MedicineAvailabilityLookupState.stale
        : switch (record.status) {
            MedicineAvailabilityStatus.available =>
              MedicineAvailabilityLookupState.available,
            MedicineAvailabilityStatus.unavailable =>
              MedicineAvailabilityLookupState.unavailable,
            MedicineAvailabilityStatus.unknown =>
              MedicineAvailabilityLookupState.unknown,
          };
    return MedicineAvailabilityLookup(
      medicineId: medicineId,
      pharmacyBranchId: branchId,
      state: state,
      record: record,
    );
  }

  Failure? _validateIds(String medicineId, String branchId) {
    if (!_medicineIds.contains(medicineId)) {
      return const Failure(
        'Medicine was not found.',
        category: FailureCategory.notFound,
      );
    }
    if (!_branches.any((branch) => branch.id == branchId)) {
      return const Failure(
        'Branch was not found.',
        category: FailureCategory.notFound,
      );
    }
    return null;
  }
}

String _key(String medicineId, String branchId) => '$medicineId::$branchId';

double _distanceMeters(Location a, Location b) {
  const earthRadiusMeters = 6371000.0;
  final latitudeDelta = _radians(b.latitude - a.latitude);
  final longitudeDelta = _radians(b.longitude - a.longitude);
  final haversine =
      math.pow(math.sin(latitudeDelta / 2), 2) +
      math.cos(_radians(a.latitude)) *
          math.cos(_radians(b.latitude)) *
          math.pow(math.sin(longitudeDelta / 2), 2);
  return 2 * earthRadiusMeters * math.asin(math.sqrt(haversine));
}

double _radians(double degrees) => degrees * math.pi / 180;
