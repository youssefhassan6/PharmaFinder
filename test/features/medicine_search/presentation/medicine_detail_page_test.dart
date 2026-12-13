import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_finder/core/error/failure.dart';
import 'package:pharma_finder/core/error/result.dart';
import 'package:pharma_finder/features/medicine_search/domain/entities/medicine.dart';
import 'package:pharma_finder/features/medicine_search/domain/usecases/get_medicine_by_id.dart';
import 'package:pharma_finder/features/medicine_search/presentation/cubit/medicine_detail_cubit.dart';
import 'package:pharma_finder/features/medicine_search/presentation/pages/medicine_detail_page.dart';

import '../fakes.dart';

void main() {
  MedicineDetailCubit buildCubit(ControlledMedicineRepository repository) {
    return MedicineDetailCubit(getMedicineById: GetMedicineById(repository));
  }

  MedicineDetailCubit buildCubitFrom(RecordingMedicineRepository repository) {
    return MedicineDetailCubit(getMedicineById: GetMedicineById(repository));
  }

  Widget buildTestApp(
    MedicineDetailCubit cubit, {
    String medicineId = 'med-paracetamol',
    VoidCallback? onBackToSearch,
  }) {
    return MaterialApp(
      home: BlocProvider<MedicineDetailCubit>.value(
        value: cubit,
        child: MedicineDetailPage(
          medicineId: medicineId,
          onBackToSearch: onBackToSearch,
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

  testWidgets('shows loading and then the medicine details', (tester) async {
    setSurface(tester);
    final repository = ControlledMedicineRepository();
    final cubit = buildCubit(repository);
    addTearDown(cubit.close);

    await tester.pumpWidget(buildTestApp(cubit));

    expect(find.byKey(const Key('medicine-detail-loading')), findsOneWidget);
    expect(repository.requestedIds.single, 'med-paracetamol');

    repository.completeGetById(
      0,
      ResultSuccess<Medicine>(
        buildMedicine(
          id: 'med-paracetamol',
          displayName: 'Paracetamol 500 mg',
          genericName: 'Paracetamol',
          brandName: 'Panadol',
          strength: '500 mg',
          dosageForm: 'Tablet',
          description: 'Pain and fever relief.',
        ),
      ),
    );
    await tester.pump();

    expect(find.byKey(const Key('medicine-detail-content')), findsOneWidget);
    expect(find.text('Paracetamol 500 mg'), findsOneWidget);
    expect(find.textContaining('Brand: Panadol'), findsOneWidget);
    expect(find.textContaining('Generic: Paracetamol'), findsOneWidget);
    expect(
      find.byKey(const Key('medicine-detail-description')),
      findsOneWidget,
    );
    expect(find.text('Pain and fever relief.'), findsOneWidget);
    expect(
      find.byKey(const Key('medicine-detail-prescription-badge')),
      findsNothing,
    );
    expect(
      find.byKey(const Key('medicine-detail-prescription-notice')),
      findsNothing,
    );
  });

  testWidgets('renders prescription classification without medical advice', (
    tester,
  ) async {
    setSurface(tester);
    final repository = RecordingMedicineRepository(
      onGetById: (medicineId) => Future<Result<Medicine>>.value(
        ResultSuccess<Medicine>(
          buildMedicine(
            id: medicineId,
            displayName: 'Amoxicillin 500 mg',
            genericName: 'Amoxicillin',
            strength: '500 mg',
            dosageForm: 'Capsule',
            requiresPrescription: true,
          ),
        ),
      ),
    );
    final cubit = buildCubitFrom(repository);
    addTearDown(cubit.close);

    await tester.pumpWidget(buildTestApp(cubit, medicineId: 'med-amoxicillin'));
    await tester.pump();

    expect(
      find.byKey(const Key('medicine-detail-prescription-badge')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('medicine-detail-prescription-notice')),
      findsOneWidget,
    );
    expect(
      find.textContaining('does not provide medical advice'),
      findsOneWidget,
    );
    expect(find.textContaining('alternative'), findsNothing);
  });

  testWidgets('shows a retryable error and then the medicine', (tester) async {
    setSurface(tester);
    var fail = true;
    final repository = RecordingMedicineRepository(
      onGetById: (medicineId) => Future<Result<Medicine>>.value(
        fail
            ? const ResultFailure<Medicine>(testNetworkFailure)
            : ResultSuccess<Medicine>(
                buildMedicine(id: medicineId, displayName: 'Recovered'),
              ),
      ),
    );
    final cubit = buildCubitFrom(repository);
    addTearDown(cubit.close);

    await tester.pumpWidget(buildTestApp(cubit));
    await tester.pump();

    expect(find.byKey(const Key('medicine-detail-error')), findsOneWidget);
    expect(find.text('Could not load medicine'), findsOneWidget);
    expect(find.text(testNetworkFailure.message), findsOneWidget);
    expect(find.byKey(const Key('medicine-detail-retry')), findsOneWidget);

    fail = false;
    await tester.tap(find.byKey(const Key('medicine-detail-retry')));
    await tester.pump();

    expect(find.byKey(const Key('medicine-detail-content')), findsOneWidget);
    expect(find.text('Recovered'), findsOneWidget);
    expect(repository.requestedIds, <String>[
      'med-paracetamol',
      'med-paracetamol',
    ]);
  });

  testWidgets('a not-found error hides retry and offers a back action', (
    tester,
  ) async {
    setSurface(tester);
    final cubit = buildCubitFrom(
      RecordingMedicineRepository(
        onGetById: (_) => Future<Result<Medicine>>.value(
          const ResultFailure<Medicine>(
            Failure(
              'The medicine does not exist.',
              code: 'medicine_search.not_found',
              category: FailureCategory.notFound,
            ),
          ),
        ),
      ),
    );
    addTearDown(cubit.close);

    await tester.pumpWidget(buildTestApp(cubit, onBackToSearch: () {}));
    await tester.pump();

    expect(find.text('Medicine not found'), findsOneWidget);
    expect(find.byKey(const Key('medicine-detail-retry')), findsNothing);
    expect(find.byKey(const Key('medicine-detail-back')), findsOneWidget);
  });

  testWidgets('invokes the back-to-search integration hook', (tester) async {
    setSurface(tester);
    var backPressed = false;
    final repository = RecordingMedicineRepository();
    final cubit = buildCubitFrom(repository);
    addTearDown(cubit.close);

    await tester.pumpWidget(
      buildTestApp(cubit, onBackToSearch: () => backPressed = true),
    );
    await tester.pump();

    await tester.tap(find.byKey(const Key('medicine-detail-appbar-back')));
    await tester.pump();

    expect(backPressed, isTrue);
  });

  testWidgets('lays out without overflow on narrow and wide screens', (
    tester,
  ) async {
    setSurface(tester, size: const Size(320, 560));
    final repository = RecordingMedicineRepository(
      onGetById: (medicineId) => Future<Result<Medicine>>.value(
        ResultSuccess<Medicine>(
          buildMedicine(
            id: medicineId,
            displayName: 'Amoxicillin 500 mg',
            genericName: 'Amoxicillin',
            brandName: 'Amoxil',
            strength: '500 mg',
            dosageForm: 'Capsule',
            description:
                'A long catalog description that should wrap without '
                'overflowing on compact screens.',
            requiresPrescription: true,
          ),
        ),
      ),
    );
    final cubit = buildCubitFrom(repository);
    addTearDown(cubit.close);

    await tester.pumpWidget(buildTestApp(cubit));
    await tester.pump();
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(1400, 900);
    await tester.pump();

    expect(find.byKey(const Key('medicine-detail-content')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
