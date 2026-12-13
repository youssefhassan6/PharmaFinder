import 'package:flutter/material.dart' hide Page;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_finder/core/error/result.dart';
import 'package:pharma_finder/features/medicine_search/domain/entities/medicine.dart';
import 'package:pharma_finder/features/medicine_search/domain/repositories/medicine_repository.dart';
import 'package:pharma_finder/features/medicine_search/domain/usecases/search_medicines.dart';
import 'package:pharma_finder/features/medicine_search/presentation/cubit/medicine_search_cubit.dart';
import 'package:pharma_finder/features/medicine_search/presentation/pages/medicine_search_page.dart';

import '../fakes.dart';

void main() {
  MedicineSearchCubit buildCubit(MedicineRepository repository) {
    return MedicineSearchCubit(
      searchMedicines: SearchMedicines(repository),
      debounceDuration: Duration.zero,
    );
  }

  Widget buildTestApp(
    MedicineSearchCubit cubit, {
    String? initialQuery,
    ValueChanged<Medicine>? onMedicineSelected,
  }) {
    return MaterialApp(
      home: BlocProvider<MedicineSearchCubit>.value(
        value: cubit,
        child: MedicineSearchPage(
          initialQuery: initialQuery,
          onMedicineSelected: onMedicineSelected,
        ),
      ),
    );
  }

  void setSurface(WidgetTester tester, {Size size = const Size(900, 1400)}) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> settleSearch(WidgetTester tester) async {
    await tester.pump();
    await tester.pump();
  }

  testWidgets('shows loading and then a successful result list', (
    tester,
  ) async {
    setSurface(tester);
    final repository = ControlledMedicineRepository();
    final cubit = buildCubit(repository);
    addTearDown(cubit.close);

    await tester.pumpWidget(buildTestApp(cubit));

    expect(find.byKey(const Key('medicine-search-loading')), findsOneWidget);

    repository.completeSearch(
      0,
      ResultSuccess<Page<Medicine>>(Page<Medicine>(items: buildMedicineList())),
    );
    await settleSearch(tester);

    expect(find.byKey(const Key('medicine-search-results')), findsOneWidget);
    expect(find.text('Paracetamol 500 mg'), findsOneWidget);
    expect(find.text('Amoxicillin 500 mg'), findsOneWidget);
    expect(find.text('Prescription'), findsOneWidget);
  });

  testWidgets('shows the empty state with a clear action', (tester) async {
    setSurface(tester);
    final repository = RecordingMedicineRepository(
      onSearch: (query) => Future<Result<Page<Medicine>>>.value(
        ResultSuccess<Page<Medicine>>(
          Page<Medicine>(
            items: query.text == null
                ? buildMedicineList()
                : const <Medicine>[],
          ),
        ),
      ),
    );
    final cubit = buildCubit(repository);
    addTearDown(cubit.close);

    await tester.pumpWidget(buildTestApp(cubit, initialQuery: 'xyz'));
    await settleSearch(tester);

    expect(find.byKey(const Key('medicine-search-empty')), findsOneWidget);
    expect(find.text('No medicines found'), findsOneWidget);
    expect(find.textContaining('Nothing matched “xyz”'), findsOneWidget);

    await tester.tap(find.byKey(const Key('medicine-search-empty-clear')));
    await settleSearch(tester);

    expect(find.byKey(const Key('medicine-search-results')), findsOneWidget);
    expect(repository.queries.last.text, isNull);
    final textField = tester.widget<TextField>(
      find.byKey(const Key('medicine-search-field')),
    );
    expect(textField.controller?.text, isEmpty);
  });

  testWidgets('shows an error and retries the failed search', (tester) async {
    setSurface(tester);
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

    await tester.pumpWidget(buildTestApp(cubit));
    await settleSearch(tester);

    expect(find.byKey(const Key('medicine-search-error')), findsOneWidget);
    expect(find.text(testNetworkFailure.message), findsOneWidget);

    fail = false;
    await tester.tap(find.byKey(const Key('medicine-search-retry')));
    await settleSearch(tester);

    expect(find.byKey(const Key('medicine-search-results')), findsOneWidget);
    expect(repository.queries, hasLength(2));
  });

  testWidgets('typing triggers a search and the clear action resets it', (
    tester,
  ) async {
    setSurface(tester);
    final repository = RecordingMedicineRepository();
    final cubit = buildCubit(repository);
    addTearDown(cubit.close);

    await tester.pumpWidget(buildTestApp(cubit));
    await settleSearch(tester);

    await tester.enterText(
      find.byKey(const Key('medicine-search-field')),
      '  amox  ',
    );
    await settleSearch(tester);

    expect(repository.queries.last.text, 'amox');
    expect(find.byKey(const Key('medicine-search-clear')), findsOneWidget);

    await tester.tap(find.byKey(const Key('medicine-search-clear')));
    await settleSearch(tester);

    final textField = tester.widget<TextField>(
      find.byKey(const Key('medicine-search-field')),
    );
    expect(textField.controller?.text, isEmpty);
    expect(repository.queries.last.text, isNull);
  });

  testWidgets('reports the selected medicine through the integration hook', (
    tester,
  ) async {
    setSurface(tester);
    final repository = RecordingMedicineRepository();
    final cubit = buildCubit(repository);
    addTearDown(cubit.close);
    Medicine? selected;

    await tester.pumpWidget(
      buildTestApp(
        cubit,
        onMedicineSelected: (medicine) => selected = medicine,
      ),
    );
    await settleSearch(tester);

    await tester.tap(
      find.byKey(
        const ValueKey<String>('medicine-search-card-med-paracetamol'),
      ),
    );
    await tester.pump();

    expect(selected?.id, 'med-paracetamol');
    expect(find.text('View details'), findsWidgets);
  });

  testWidgets('loads and appends a second page from the list footer', (
    tester,
  ) async {
    setSurface(tester);
    final repository = RecordingMedicineRepository(
      onSearch: (query) {
        if (query.pageCursor == null) {
          return Future<Result<Page<Medicine>>>.value(
            ResultSuccess<Page<Medicine>>(
              Page<Medicine>(
                items: <Medicine>[
                  buildMedicine(id: 'med-1', displayName: 'Medicine One'),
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
                buildMedicine(id: 'med-2', displayName: 'Medicine Two'),
              ],
            ),
          ),
        );
      },
    );
    final cubit = buildCubit(repository);
    addTearDown(cubit.close);

    await tester.pumpWidget(buildTestApp(cubit));
    await settleSearch(tester);

    expect(find.text('Medicine One'), findsOneWidget);
    expect(find.text('Medicine Two'), findsNothing);

    await tester.tap(find.byKey(const Key('medicine-search-load-more')));
    await settleSearch(tester);

    expect(find.text('Medicine One'), findsOneWidget);
    expect(find.text('Medicine Two'), findsOneWidget);
    expect(repository.queries.last.pageCursor, 'cursor-2');
  });

  testWidgets('lays out without overflow on narrow and wide screens', (
    tester,
  ) async {
    setSurface(tester, size: const Size(360, 640));
    final repository = RecordingMedicineRepository();
    final cubit = buildCubit(repository);
    addTearDown(cubit.close);

    await tester.pumpWidget(buildTestApp(cubit));
    await settleSearch(tester);
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(1400, 900);
    await tester.pump();

    expect(find.byKey(const Key('medicine-search-results')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
