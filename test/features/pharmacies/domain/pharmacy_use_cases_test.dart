import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_finder/core/error/failure.dart';
import 'package:pharma_finder/core/error/result.dart';
import 'package:pharma_finder/features/pharmacies/data/datasources/medicine_availability_local_data_source.dart';
import 'package:pharma_finder/features/pharmacies/data/datasources/pharmacy_local_data_source.dart';
import 'package:pharma_finder/features/pharmacies/data/repositories/medicine_availability_repository_impl.dart';
import 'package:pharma_finder/features/pharmacies/data/repositories/pharmacy_repository_impl.dart';
import 'package:pharma_finder/features/pharmacies/domain/entities/medicine_availability_lookup.dart';
import 'package:pharma_finder/features/pharmacies/domain/entities/nearby_medicine_availability.dart';
import 'package:pharma_finder/features/pharmacies/domain/entities/pharmacy.dart';
import 'package:pharma_finder/features/pharmacies/domain/entities/pharmacy_branch.dart';
import 'package:pharma_finder/features/pharmacies/domain/usecases/find_nearby_medicine_availability_use_case.dart';
import 'package:pharma_finder/features/pharmacies/domain/usecases/get_branch_detail_use_case.dart';
import 'package:pharma_finder/features/pharmacies/domain/usecases/get_medicine_availability_use_case.dart';
import 'package:pharma_finder/features/pharmacies/domain/usecases/get_pharmacy_detail_use_case.dart';
import 'package:pharma_finder/features/pharmacies/domain/usecases/list_branches_use_case.dart';
import 'package:pharma_finder/features/pharmacies/domain/usecases/list_pharmacies_use_case.dart';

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

  test('ListPharmaciesUseCase normalizes blank search and filters activeOnly', () async {
    final useCase = ListPharmaciesUseCase(pharmacyRepository);

    final activeResult = await useCase(searchText: '   ', activeOnly: true);
    final active = (activeResult as dynamic).value as List<Pharmacy>;
    expect(active.length, 3);
    expect(active.every((pharmacy) => pharmacy.isActive), isTrue);
  });

  test('ListBranchesUseCase filters by pharmacyId and activeOnly', () async {
    final useCase = ListBranchesUseCase(pharmacyRepository);

    final result = await useCase(pharmacyId: 'pharmacy-3', activeOnly: true);
    final branches = (result as dynamic).value as List<PharmacyBranch>;
    expect(branches.length, 1);
    expect(branches.single.id, 'branch-5');
  });

  test('GetPharmacyDetailUseCase returns pharmacy with only its branches', () async {
    final useCase = GetPharmacyDetailUseCase(pharmacyRepository);

    final result = await useCase('pharmacy-1');
    final detail = (result as dynamic).value as PharmacyDetail;
    expect(detail.pharmacy.id, 'pharmacy-1');
    expect(detail.branches.length, 2);
    expect(
      detail.branches.every((branch) => branch.pharmacyId == 'pharmacy-1'),
      isTrue,
    );
  });

  test('GetBranchDetailUseCase verifies expectedPharmacyId and loads optional availability', () async {
    final useCase = GetBranchDetailUseCase(
      pharmacyRepository: pharmacyRepository,
      availabilityRepository: availabilityRepository,
    );

    final ok = await useCase(
      pharmacyBranchId: 'branch-1',
      expectedPharmacyId: 'pharmacy-1',
      medicineId: 'medicine-1',
    );
    final detail = (ok as dynamic).value as BranchDetail;
    expect(detail.branch.id, 'branch-1');
    expect(detail.pharmacy.id, 'pharmacy-1');
    expect(detail.availability!.state, MedicineAvailabilityLookupState.available);

    final mismatch = await useCase(
      pharmacyBranchId: 'branch-1',
      expectedPharmacyId: 'pharmacy-2',
    );
    expect((mismatch as dynamic).failure.category, FailureCategory.notFound);
  });

  test('GetMedicineAvailabilityUseCase validates blank IDs', () async {
    final useCase = GetMedicineAvailabilityUseCase(availabilityRepository);
    final result = await useCase(medicineId: ' ', pharmacyBranchId: 'branch-1');
    expect((result as dynamic).failure.category, FailureCategory.validation);
  });

  test('FindNearbyMedicineAvailabilityUseCase maps ArgumentError to validation failure', () async {
    final useCase = FindNearbyMedicineAvailabilityUseCase(
      availabilityRepository,
    );

    final invalidLocation = await useCase(
      medicineId: 'medicine-1',
      latitude: 120,
      longitude: 31.2,
      radiusMeters: 5000,
      pageSize: 10,
    );
    expect(
      (invalidLocation as dynamic).failure.category,
      FailureCategory.validation,
    );

    final valid = await useCase(
      medicineId: 'medicine-1',
      latitude: 30.0444,
      longitude: 31.2357,
      radiusMeters: 5000,
      pageSize: 10,
    );
    final page = (valid as dynamic).value as Page<NearbyMedicineAvailabilityResult>;
    expect(page.items, isNotEmpty);
  });
}
