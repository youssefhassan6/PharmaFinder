import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_finder/core/error/failure.dart';
import 'package:pharma_finder/core/error/result.dart';
import 'package:pharma_finder/features/medicine_search/domain/entities/medicine.dart';
import 'package:pharma_finder/features/medicine_search/domain/usecases/get_medicine_by_id.dart';

import '../fakes.dart';

void main() {
  test('trims the ID and delegates to the repository', () async {
    final repository = RecordingMedicineRepository();
    final useCase = GetMedicineById(repository);

    final result = await useCase('  med-paracetamol  ');

    expect(result, isA<ResultSuccess<Medicine>>());
    expect(repository.requestedIds, <String>['med-paracetamol']);
  });

  test(
    'returns validation for a blank ID without calling the repository',
    () async {
      final repository = RecordingMedicineRepository();
      final useCase = GetMedicineById(repository);

      final result = await useCase('   ');

      expect(result, isA<ResultFailure<Medicine>>());
      final failure = (result as ResultFailure<Medicine>).failure;
      expect(failure.category, FailureCategory.validation);
      expect(failure.code, 'medicine_search.missing_id');
      expect(repository.requestedIds, isEmpty);
    },
  );

  test('passes repository failures through unchanged', () async {
    final repository = RecordingMedicineRepository(
      onGetById: (_) => Future<Result<Medicine>>.value(
        const ResultFailure<Medicine>(
          Failure(
            'Medicine was not found.',
            category: FailureCategory.notFound,
          ),
        ),
      ),
    );
    final useCase = GetMedicineById(repository);

    final result = await useCase('missing');

    expect(result, isA<ResultFailure<Medicine>>());
    expect(
      (result as ResultFailure<Medicine>).failure.category,
      FailureCategory.notFound,
    );
  });
}
