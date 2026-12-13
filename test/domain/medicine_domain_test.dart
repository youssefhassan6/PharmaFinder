import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_finder/features/medicine_search/domain/entities/medicine.dart';
import 'package:pharma_finder/features/medicine_search/domain/entities/medicine_query.dart';

import '../fixtures/medicine_fakes.dart';

void main() {
  test('medicine enforces required opaque ID and display name', () {
    expect(
      () => Medicine(
        id: ' ',
        displayName: 'Medicine',
        requiresPrescription: false,
      ),
      throwsArgumentError,
    );
    expect(
      () => Medicine(
        id: 'medicine-1',
        displayName: ' ',
        requiresPrescription: false,
      ),
      throwsArgumentError,
    );
  });

  test(
    'fake medicine repository returns deterministic search results',
    () async {
      final repository = FakeMedicineRepository();
      final result = await repository.search(
        MedicineQuery(text: 'paracetamol', pageSize: 10),
      );

      final page = (result as dynamic).value;
      expect(page.items, hasLength(1));
      expect(page.items.single.id, 'medicine-1');
    },
  );

  test('medicine query validates page size and non-blank cursor', () {
    expect(() => MedicineQuery(pageSize: 0), throwsArgumentError);
    expect(
      () => MedicineQuery(pageCursor: ' ', pageSize: 1),
      throwsArgumentError,
    );
  });
}
