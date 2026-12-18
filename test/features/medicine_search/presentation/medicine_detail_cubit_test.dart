import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_finder/core/error/failure.dart';
import 'package:pharma_finder/core/error/result.dart';
import 'package:pharma_finder/features/medicine_search/domain/entities/medicine.dart';
import 'package:pharma_finder/features/medicine_search/domain/usecases/get_medicine_by_id.dart';
import 'package:pharma_finder/features/medicine_search/presentation/cubit/medicine_detail_cubit.dart';
import 'package:pharma_finder/shared/models/async_state.dart';

import '../fakes.dart';

void main() {
  MedicineDetailCubit buildCubit(RecordingMedicineRepository repository) {
    return MedicineDetailCubit(getMedicineById: GetMedicineById(repository));
  }

  test('starts in the shared initial state', () {
    final cubit = buildCubit(RecordingMedicineRepository());
    addTearDown(cubit.close);

    expect(cubit.state.medicineId, isEmpty);
    expect(cubit.state.result, isA<AsyncInitial<Medicine>>());
    expect(cubit.state.medicine, isNull);
    expect(cubit.state.failure, isNull);
    expect(cubit.state.isLoading, isFalse);
    expect(cubit.state.hasError, isFalse);
  });

  test('loads a medicine, trimming the opaque ID', () async {
    final repository = ControlledMedicineRepository();
    final cubit = MedicineDetailCubit(
      getMedicineById: GetMedicineById(repository),
    );
    addTearDown(cubit.close);
    final medicine = buildMedicine(
      id: 'med-1',
      displayName: 'Paracetamol 500 mg',
      genericName: 'Paracetamol',
      description: 'Pain and fever relief.',
    );

    final load = cubit.load('  med-1  ');

    expect(repository.requestedIds.single, 'med-1');
    expect(cubit.state.medicineId, 'med-1');
    expect(cubit.state.result, isA<AsyncLoading<Medicine>>());
    expect(cubit.state.isLoading, isTrue);

    repository.completeGetById(0, ResultSuccess<Medicine>(medicine));
    await load;

    expect(cubit.state.result, isA<AsyncSuccess<Medicine>>());
    expect(cubit.state.medicine?.id, 'med-1');
    expect(cubit.state.failure, isNull);
  });

  test('represents a not-found result as AsyncFailure', () async {
    const failure = Failure(
      'The medicine does not exist.',
      code: 'medicine_search.not_found',
      category: FailureCategory.notFound,
    );
    final cubit = buildCubit(
      RecordingMedicineRepository(
        onGetById: (_) => Future<Result<Medicine>>.value(
          const ResultFailure<Medicine>(failure),
        ),
      ),
    );
    addTearDown(cubit.close);

    await cubit.load('missing');

    expect(cubit.state.result, isA<AsyncFailure<Medicine>>());
    expect(cubit.state.failure, same(failure));
    expect(cubit.state.hasError, isTrue);
    expect(cubit.state.medicine, isNull);
  });

  test('retry repeats the most recently requested ID', () async {
    var fail = true;
    final repository = RecordingMedicineRepository(
      onGetById: (medicineId) => Future<Result<Medicine>>.value(
        fail
            ? const ResultFailure<Medicine>(
                Failure(
                  'The service is unavailable.',
                  category: FailureCategory.serviceUnavailable,
                ),
              )
            : ResultSuccess<Medicine>(
                buildMedicine(id: medicineId, displayName: 'Retried medicine'),
              ),
      ),
    );
    final cubit = buildCubit(repository);
    addTearDown(cubit.close);

    await cubit.load('med-9');
    expect(cubit.state.hasError, isTrue);

    fail = false;
    await cubit.retry();

    expect(repository.requestedIds, <String>['med-9', 'med-9']);
    expect(cubit.state.result, isA<AsyncSuccess<Medicine>>());
    expect(cubit.state.medicine?.displayName, 'Retried medicine');
  });

  test('a blank ID fails validation without calling the repository', () async {
    final repository = RecordingMedicineRepository();
    final cubit = MedicineDetailCubit(
      getMedicineById: GetMedicineById(repository),
    );
    addTearDown(cubit.close);

    await cubit.load('   ');

    expect(repository.requestedIds, isEmpty);
    expect(cubit.state.failure?.category, FailureCategory.validation);
  });

  test('ignores a stale response from an earlier load', () async {
    final repository = ControlledMedicineRepository();
    final cubit = MedicineDetailCubit(
      getMedicineById: GetMedicineById(repository),
    );
    addTearDown(cubit.close);

    final firstLoad = cubit.load('first');
    final secondLoad = cubit.load('second');
    expect(repository.requestedIds, <String>['first', 'second']);

    repository.completeGetById(
      1,
      ResultSuccess<Medicine>(
        buildMedicine(id: 'second', displayName: 'Second medicine'),
      ),
    );
    await secondLoad;

    repository.completeGetById(
      0,
      ResultSuccess<Medicine>(
        buildMedicine(id: 'first', displayName: 'First medicine'),
      ),
    );
    await firstLoad;

    expect(cubit.state.medicineId, 'second');
    expect(cubit.state.medicine?.displayName, 'Second medicine');
  });
}
