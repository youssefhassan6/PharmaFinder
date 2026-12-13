import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_finder/core/error/failure.dart';
import 'package:pharma_finder/features/pharmacies/data/datasources/pharmacy_local_data_source.dart';
import 'package:pharma_finder/features/pharmacies/data/repositories/pharmacy_repository_impl.dart';
import 'package:pharma_finder/features/pharmacies/domain/entities/pharmacy.dart';
import 'package:pharma_finder/features/pharmacies/domain/entities/pharmacy_branch.dart';
import 'package:pharma_finder/features/pharmacies/domain/entities/pharmacy_filters.dart';

void main() {
  late PharmacyRepositoryImpl repository;

  setUp(() {
    repository = PharmacyRepositoryImpl(
      localDataSource: MockPharmacyLocalDataSource(),
    );
  });

  test('listPharmacies returns all seeded pharmacies and filters by text', () async {
    final allResult = await repository.listPharmacies();
    final all = (allResult as dynamic).value as List<Pharmacy>;
    expect(all.length, 4);

    final filteredResult = await repository.listPharmacies(
      filter: PharmacyFilter(text: 'central'),
    );
    final filtered = (filteredResult as dynamic).value as List<Pharmacy>;
    expect(filtered.length, 1);
    expect(filtered.single.id, 'pharmacy-1');
  });

  test('getPharmacy returns pharmacy, notFound, and validation failures', () async {
    final found = await repository.getPharmacy('pharmacy-2');
    expect(((found as dynamic).value as Pharmacy).displayName, 'North Pharmacy');

    final missing = await repository.getPharmacy('pharmacy-missing');
    expect((missing as dynamic).failure.category, FailureCategory.notFound);

    final blank = await repository.getPharmacy('   ');
    expect((blank as dynamic).failure.category, FailureCategory.validation);
  });

  test('listBranches and getBranch resolve seeded branches and errors', () async {
    final branchesResult = await repository.listBranches(
      filter: BranchFilter(text: 'Maadi'),
    );
    final branches = (branchesResult as dynamic).value as List<PharmacyBranch>;
    expect(branches.single.id, 'branch-5');

    final missingBranch = await repository.getBranch('branch-missing');
    expect((missingBranch as dynamic).failure.category, FailureCategory.notFound);
  });

  test('repository maps data source exceptions to typed Failure', () async {
    final failingRepository = PharmacyRepositoryImpl(
      localDataSource: MockPharmacyLocalDataSource(
        simulatedError: () => const PharmacyDataSourceException(
          'Offline mode',
          category: FailureCategory.network,
          code: 'offline',
        ),
      ),
    );

    final result = await failingRepository.listPharmacies();
    final failure = (result as dynamic).failure as Failure;
    expect(failure.category, FailureCategory.network);
    expect(failure.code, 'offline');
    expect(failure.message, 'Offline mode');
  });
}
