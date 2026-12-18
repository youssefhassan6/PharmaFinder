import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_finder/core/error/result.dart';
import 'package:pharma_finder/features/medicine_search/domain/entities/medicine.dart';
import 'package:pharma_finder/features/medicine_search/domain/usecases/search_medicines.dart';
import 'package:pharma_finder/features/medicine_search/presentation/cubit/medicine_search_cubit.dart';
import 'package:pharma_finder/shared/models/async_state.dart';

import '../fakes.dart';

void main() {
  MedicineSearchCubit buildCubit(RecordingMedicineRepository repository) {
    return MedicineSearchCubit(
      searchMedicines: SearchMedicines(repository),
      debounceDuration: Duration.zero,
    );
  }

  Future<void> flushAsyncWork() async {
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
  }

  test('starts in the shared initial state', () async {
    final cubit = buildCubit(RecordingMedicineRepository());
    addTearDown(cubit.close);

    expect(cubit.state.query, isEmpty);
    expect(cubit.state.results, isA<AsyncInitial<Page<Medicine>>>());
    expect(cubit.state.medicines, isEmpty);
    expect(cubit.state.canLoadMore, isFalse);
  });

  test('emits loading then success for a normalized search', () async {
    final repository = ControlledMedicineRepository();
    final cubit = MedicineSearchCubit(
      searchMedicines: SearchMedicines(repository),
      debounceDuration: Duration.zero,
    );
    addTearDown(cubit.close);
    final page = Page<Medicine>(items: buildMedicineList());

    final search = cubit.search('  Paracetamol  ');

    expect(cubit.state.query, 'Paracetamol');
    expect(cubit.state.results, isA<AsyncLoading<Page<Medicine>>>());
    expect(repository.queries.single.text, 'Paracetamol');

    repository.completeSearch(0, ResultSuccess<Page<Medicine>>(page));
    await search;

    expect(cubit.state.results, isA<AsyncSuccess<Page<Medicine>>>());
    expect(cubit.state.medicines, hasLength(3));
  });

  test('represents an empty result as a successful empty page', () async {
    final cubit = buildCubit(
      RecordingMedicineRepository(
        onSearch: (_) => Future<Result<Page<Medicine>>>.value(
          ResultSuccess<Page<Medicine>>(Page<Medicine>(items: const [])),
        ),
      ),
    );
    addTearDown(cubit.close);

    await cubit.search('nothing');

    expect(cubit.state.results, isA<AsyncSuccess<Page<Medicine>>>());
    expect(cubit.state.isEmpty, isTrue);
  });

  test('surfaces repository failures as AsyncFailure', () async {
    final cubit = buildCubit(
      RecordingMedicineRepository(
        onSearch: (_) => Future<Result<Page<Medicine>>>.value(
          const ResultFailure<Page<Medicine>>(testNetworkFailure),
        ),
      ),
    );
    addTearDown(cubit.close);

    await cubit.search('paracetamol');

    expect(cubit.state.results, isA<AsyncFailure<Page<Medicine>>>());
    final failure =
        (cubit.state.results as AsyncFailure<Page<Medicine>>).failure;
    expect(failure, same(testNetworkFailure));
  });

  test('ignores a stale response from an earlier search', () async {
    final repository = ControlledMedicineRepository();
    final cubit = MedicineSearchCubit(
      searchMedicines: SearchMedicines(repository),
      debounceDuration: Duration.zero,
    );
    addTearDown(cubit.close);

    final firstSearch = cubit.search('first');
    final secondSearch = cubit.search('second');
    expect(repository.queries, hasLength(2));

    repository.completeSearch(
      1,
      ResultSuccess<Page<Medicine>>(
        Page<Medicine>(
          items: <Medicine>[
            buildMedicine(id: 'med-second', displayName: 'Second result'),
          ],
        ),
      ),
    );
    await secondSearch;

    repository.completeSearch(
      0,
      ResultSuccess<Page<Medicine>>(
        Page<Medicine>(
          items: <Medicine>[
            buildMedicine(id: 'med-first', displayName: 'First result'),
          ],
        ),
      ),
    );
    await firstSearch;

    expect(cubit.state.query, 'second');
    expect(cubit.state.medicines.single.id, 'med-second');
  });

  test('loadMore appends the next page and uses its cursor', () async {
    final cubit = buildCubit(
      RecordingMedicineRepository(
        onSearch: (query) {
          if (query.pageCursor == null) {
            return Future<Result<Page<Medicine>>>.value(
              ResultSuccess<Page<Medicine>>(
                Page<Medicine>(
                  items: <Medicine>[
                    buildMedicine(id: 'med-1', displayName: 'One'),
                    buildMedicine(id: 'med-2', displayName: 'Two'),
                  ],
                  nextCursor: 'cursor-2',
                ),
              ),
            );
          }
          return Future<Result<Page<Medicine>>>.value(
            ResultSuccess<Page<Medicine>>(
              Page<Medicine>(
                items: <Medicine>[
                  buildMedicine(id: 'med-3', displayName: 'Three'),
                ],
              ),
            ),
          );
        },
      ),
    );
    addTearDown(cubit.close);

    await cubit.search('query');
    expect(cubit.state.medicines, hasLength(2));
    expect(cubit.state.canLoadMore, isTrue);

    await cubit.loadMore();

    expect(cubit.state.medicines.map((medicine) => medicine.id), <String>[
      'med-1',
      'med-2',
      'med-3',
    ]);
    expect(cubit.state.nextCursor, isNull);
    expect(cubit.state.isLoadingMore, isFalse);
    expect(cubit.state.canLoadMore, isFalse);
  });

  test('loadMore keeps existing results on failure and can retry', () async {
    var loadMoreFails = true;
    final cubit = buildCubit(
      RecordingMedicineRepository(
        onSearch: (query) {
          if (query.pageCursor == null) {
            return Future<Result<Page<Medicine>>>.value(
              ResultSuccess<Page<Medicine>>(
                Page<Medicine>(
                  items: <Medicine>[
                    buildMedicine(id: 'med-1', displayName: 'One'),
                  ],
                  nextCursor: 'cursor-2',
                ),
              ),
            );
          }
          if (loadMoreFails) {
            return Future<Result<Page<Medicine>>>.value(
              const ResultFailure<Page<Medicine>>(testNetworkFailure),
            );
          }
          return Future<Result<Page<Medicine>>>.value(
            ResultSuccess<Page<Medicine>>(
              Page<Medicine>(
                items: <Medicine>[
                  buildMedicine(id: 'med-2', displayName: 'Two'),
                ],
              ),
            ),
          );
        },
      ),
    );
    addTearDown(cubit.close);

    await cubit.search('query');
    await cubit.loadMore();

    expect(cubit.state.medicines, hasLength(1));
    expect(cubit.state.loadMoreFailure, same(testNetworkFailure));
    expect(cubit.state.isLoadingMore, isFalse);
    expect(cubit.state.canLoadMore, isTrue);

    loadMoreFails = false;
    await cubit.loadMore();

    expect(cubit.state.medicines, hasLength(2));
    expect(cubit.state.loadMoreFailure, isNull);
  });

  test('queryChanged runs a debounced search', () async {
    final repository = RecordingMedicineRepository();
    final cubit = buildCubit(repository);
    addTearDown(cubit.close);

    cubit.queryChanged('  paracetamol  ');
    await flushAsyncWork();

    expect(repository.queries.last.text, 'paracetamol');
    expect(cubit.state.query, 'paracetamol');
    expect(cubit.state.results, isA<AsyncSuccess<Page<Medicine>>>());
  });

  test('retry repeats the failed query', () async {
    var fail = true;
    final repository = RecordingMedicineRepository(
      onSearch: (_) => Future<Result<Page<Medicine>>>.value(
        fail
            ? const ResultFailure<Page<Medicine>>(testNetworkFailure)
            : ResultSuccess<Page<Medicine>>(
                Page<Medicine>(items: buildMedicineList()),
              ),
      ),
    );
    final cubit = buildCubit(repository);
    addTearDown(cubit.close);

    await cubit.search('paracetamol');
    expect(cubit.state.results, isA<AsyncFailure<Page<Medicine>>>());

    fail = false;
    await cubit.retry();

    expect(repository.queries.map((query) => query.text).toList(), <String>[
      'paracetamol',
      'paracetamol',
    ]);
    expect(cubit.state.results, isA<AsyncSuccess<Page<Medicine>>>());
  });

  test('clear returns to browsing the full catalog', () async {
    final repository = RecordingMedicineRepository();
    final cubit = buildCubit(repository);
    addTearDown(cubit.close);

    await cubit.search('paracetamol');
    await cubit.clear();

    expect(repository.queries.last.text, isNull);
    expect(cubit.state.query, isEmpty);
    expect(cubit.state.results, isA<AsyncSuccess<Page<Medicine>>>());
  });
}
