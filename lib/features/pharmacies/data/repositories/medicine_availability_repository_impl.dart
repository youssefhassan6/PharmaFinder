import 'dart:math' as math;

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/location.dart';
import '../../domain/entities/medicine_availability.dart';
import '../../domain/entities/medicine_availability_lookup.dart';
import '../../domain/entities/nearby_medicine_availability.dart';
import '../../domain/entities/pharmacy_branch.dart';
import '../../domain/repositories/medicine_availability_repository.dart';
import '../datasources/medicine_availability_local_data_source.dart';
import '../datasources/pharmacy_local_data_source.dart';
import '../datasources/pharmacy_mock_seed_data.dart';
import 'pharmacy_failure_mapper.dart';

/// Mock/local implementation of [MedicineAvailabilityRepository].
final class MedicineAvailabilityRepositoryImpl
    implements MedicineAvailabilityRepository {
  MedicineAvailabilityRepositoryImpl({
    required MedicineAvailabilityLocalDataSource availabilityDataSource,
    required PharmacyLocalDataSource pharmacyDataSource,
    DateTime Function()? clock,
    this.fallbackFreshnessThreshold,
  }) : _availabilityDataSource = availabilityDataSource,
       _pharmacyDataSource = pharmacyDataSource,
       _clock = clock ?? (() => defaultPharmacyMockNow);

  final MedicineAvailabilityLocalDataSource _availabilityDataSource;
  final PharmacyLocalDataSource _pharmacyDataSource;
  final DateTime Function() _clock;

  /// Optional product-configured freshness threshold when `validUntil` is absent.
  ///
  /// Kept nullable by default so no unagreed freshness policy is invented.
  final Duration? fallbackFreshnessThreshold;

  @override
  Future<Result<MedicineAvailabilityLookup>> getAvailability(
    String medicineId,
    String pharmacyBranchId,
  ) async {
    if (medicineId.trim().isEmpty || pharmacyBranchId.trim().isEmpty) {
      return const ResultFailure<MedicineAvailabilityLookup>(
        Failure(
          'Medicine ID and branch ID must not be blank.',
          category: FailureCategory.validation,
        ),
      );
    }
    try {
      final medicineKnown = await _availabilityDataSource.medicineExists(
        medicineId,
      );
      if (!medicineKnown) {
        return const ResultFailure<MedicineAvailabilityLookup>(
          Failure(
            'Medicine was not found.',
            category: FailureCategory.notFound,
          ),
        );
      }

      final branchModel = await _pharmacyDataSource.findBranchById(
        pharmacyBranchId,
      );
      if (branchModel == null) {
        return const ResultFailure<MedicineAvailabilityLookup>(
          Failure('Branch was not found.', category: FailureCategory.notFound),
        );
      }

      final lookup = await _resolveLookup(
        medicineId: medicineId,
        pharmacyBranchId: pharmacyBranchId,
        now: _clock().toUtc(),
      );
      return ResultSuccess<MedicineAvailabilityLookup>(lookup);
    } catch (error) {
      return ResultFailure<MedicineAvailabilityLookup>(mapPharmacyError(error));
    }
  }

  @override
  Future<Result<List<MedicineAvailabilityLookup>>> listAvailability(
    String medicineId,
    List<String>? branchIds,
  ) async {
    if (medicineId.trim().isEmpty) {
      return const ResultFailure<List<MedicineAvailabilityLookup>>(
        Failure(
          'Medicine ID must not be blank.',
          category: FailureCategory.validation,
        ),
      );
    }
    if (branchIds != null && branchIds.any((id) => id.trim().isEmpty)) {
      return const ResultFailure<List<MedicineAvailabilityLookup>>(
        Failure(
          'Branch IDs must not be blank.',
          category: FailureCategory.validation,
        ),
      );
    }

    try {
      final medicineKnown = await _availabilityDataSource.medicineExists(
        medicineId,
      );
      if (!medicineKnown) {
        return const ResultFailure<List<MedicineAvailabilityLookup>>(
          Failure(
            'Medicine was not found.',
            category: FailureCategory.notFound,
          ),
        );
      }

      final branchModels = await _pharmacyDataSource.getBranches();
      final knownBranchIds = branchModels.map((branch) => branch.id).toSet();
      final targetBranchIds =
          branchIds ?? branchModels.map((branch) => branch.id).toList();

      for (final branchId in targetBranchIds) {
        if (!knownBranchIds.contains(branchId)) {
          return const ResultFailure<List<MedicineAvailabilityLookup>>(
            Failure(
              'Branch was not found.',
              category: FailureCategory.notFound,
            ),
          );
        }
      }

      final now = _clock().toUtc();
      final lookups = <MedicineAvailabilityLookup>[];
      for (final branchId in targetBranchIds) {
        lookups.add(
          await _resolveLookup(
            medicineId: medicineId,
            pharmacyBranchId: branchId,
            now: now,
          ),
        );
      }
      return ResultSuccess<List<MedicineAvailabilityLookup>>(
        List<MedicineAvailabilityLookup>.unmodifiable(lookups),
      );
    } catch (error) {
      return ResultFailure<List<MedicineAvailabilityLookup>>(
        mapPharmacyError(error),
      );
    }
  }

  @override
  Future<Result<Page<NearbyMedicineAvailabilityResult>>>
  findNearbyMedicineAvailability(NearbyMedicineAvailabilityQuery query) async {
    try {
      final medicineKnown = await _availabilityDataSource.medicineExists(
        query.medicineId,
      );
      if (!medicineKnown) {
        return const ResultFailure<Page<NearbyMedicineAvailabilityResult>>(
          Failure(
            'Medicine was not found.',
            category: FailureCategory.notFound,
          ),
        );
      }

      final branchModels = await _pharmacyDataSource.getBranches();
      final List<PharmacyBranch> activeBranches = branchModels
          .map((model) => model.toEntity())
          .where((branch) => branch.isActive)
          .toList();

      final now = _clock().toUtc();
      final matches = <NearbyMedicineAvailabilityResult>[];
      for (final branch in activeBranches) {
        final distance = _distanceMeters(query.customerLocation, branch.location);
        if (distance <= query.radiusMeters) {
          final availability = await _resolveLookup(
            medicineId: query.medicineId,
            pharmacyBranchId: branch.id,
            now: now,
          );
          matches.add(
            NearbyMedicineAvailabilityResult(
              branch: branch,
              availability: availability,
              distanceMeters: distance,
            ),
          );
        }
      }

      matches.sort(_compareNearbyResults);

      final startIndex = _parseCursor(query.pageCursor);
      if (startIndex == null || startIndex < 0 || startIndex > matches.length) {
        return const ResultFailure<Page<NearbyMedicineAvailabilityResult>>(
          Failure(
            'Invalid pagination cursor.',
            category: FailureCategory.validation,
          ),
        );
      }

      final endIndex = math.min(startIndex + query.pageSize, matches.length);
      return ResultSuccess<Page<NearbyMedicineAvailabilityResult>>(
        Page<NearbyMedicineAvailabilityResult>(
          items: matches.sublist(startIndex, endIndex),
          nextCursor: endIndex < matches.length ? '$endIndex' : null,
        ),
      );
    } catch (error) {
      return ResultFailure<Page<NearbyMedicineAvailabilityResult>>(
        mapPharmacyError(error),
      );
    }
  }

  Future<MedicineAvailabilityLookup> _resolveLookup({
    required String medicineId,
    required String pharmacyBranchId,
    required DateTime now,
  }) async {
    final model = await _availabilityDataSource.findAvailability(
      medicineId,
      pharmacyBranchId,
    );
    if (model == null) {
      return MedicineAvailabilityLookup.missing(
        medicineId: medicineId,
        pharmacyBranchId: pharmacyBranchId,
      );
    }

    final record = model.toEntity();
    final stale = _isStale(record, now);
    final state = stale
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
      pharmacyBranchId: pharmacyBranchId,
      state: state,
      record: record,
    );
  }

  bool _isStale(MedicineAvailability record, DateTime now) {
    if (record.validUntil != null) {
      return now.isAfter(record.validUntil!);
    }
    if (fallbackFreshnessThreshold != null) {
      return now.difference(record.observedAt) > fallbackFreshnessThreshold!;
    }
    return false;
  }

  static int? _parseCursor(String? cursor) {
    if (cursor == null) {
      return 0;
    }
    return int.tryParse(cursor);
  }

  static int _compareNearbyResults(
    NearbyMedicineAvailabilityResult a,
    NearbyMedicineAvailabilityResult b,
  ) {
    final distanceComparison = a.distanceMeters.compareTo(b.distanceMeters);
    if (distanceComparison != 0) {
      return distanceComparison;
    }
    final nameComparison = a.branch.displayName.toLowerCase().compareTo(
      b.branch.displayName.toLowerCase(),
    );
    if (nameComparison != 0) {
      return nameComparison;
    }
    return a.branch.id.compareTo(b.branch.id);
  }
}

double _distanceMeters(Location a, Location b) {
  const earthRadiusMeters = 6371000.0;
  final latDelta = _radians(b.latitude - a.latitude);
  final lngDelta = _radians(b.longitude - a.longitude);
  final haversine =
      math.pow(math.sin(latDelta / 2), 2) +
      math.cos(_radians(a.latitude)) *
          math.cos(_radians(b.latitude)) *
          math.pow(math.sin(lngDelta / 2), 2);
  final clamped = math.min(1.0, math.max(0.0, haversine.toDouble()));
  return 2 * earthRadiusMeters * math.asin(math.sqrt(clamped));
}

double _radians(double degrees) => degrees * math.pi / 180;
