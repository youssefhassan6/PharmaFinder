import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_finder/core/error/failure.dart';
import 'package:pharma_finder/core/error/result.dart';
import 'package:pharma_finder/features/medicine_search/data/datasources/medicine_local_data_source.dart';
import 'package:pharma_finder/features/medicine_search/data/models/medicine_model.dart';
import 'package:pharma_finder/features/medicine_search/data/repositories/medicine_repository_impl.dart';
import 'package:pharma_finder/features/medicine_search/domain/entities/medicine.dart';
import 'package:pharma_finder/features/medicine_search/domain/entities/medicine_query.dart';

import '../fakes.dart';

void main() {
  MedicineRepositoryImpl buildRepository({List<MedicineModel>? catalog}) {
    return MedicineRepositoryImpl(
      InMemoryMedicineLocalDataSource(medicines: catalog ?? testCatalog),
    );
  }

  group('MedicineRepositoryImpl.search', () {
    test('orders by display name and paginates with opaque cursors', () async {
      final repository = buildRepository();

      final firstResult = await repository.search(MedicineQuery(pageSize: 2));
      final firstPage = (firstResult as ResultSuccess<Page<Medicine>>).value;

      expect(firstPage.items.map((medicine) => medicine.id), <String>[
        'med-a',
        'med-b',
      ]);
      expect(firstPage.nextCursor, isNotNull);

      final secondResult = await repository.search(
        MedicineQuery(pageCursor: firstPage.nextCursor, pageSize: 2),
      );
      final secondPage = (secondResult as ResultSuccess<Page<Medicine>>).value;

      expect(secondPage.items.map((medicine) => medicine.id), <String>[
        'med-c',
      ]);
      expect(secondPage.nextCursor, isNull);
    });

    test('keeps catalog order for equal names without sorting IDs', () async {
      final repository = buildRepository(
        catalog: const <MedicineModel>[
          MedicineModel(
            id: 'z-opaque-id',
            displayName: 'Same name',
            requiresPrescription: false,
          ),
          MedicineModel(
            id: 'a-opaque-id',
            displayName: 'Same name',
            requiresPrescription: false,
          ),
        ],
      );

      final result = await repository.search(MedicineQuery(pageSize: 10));
      final page = (result as ResultSuccess<Page<Medicine>>).value;

      expect(page.items.map((medicine) => medicine.id), <String>[
        'z-opaque-id',
        'a-opaque-id',
      ]);
    });

    test(
      'matches display, generic, and brand names case-insensitively',
      () async {
        final repository = buildRepository();

        Future<List<String>> searchIds(String text) async {
          final result = await repository.search(
            MedicineQuery(text: text, pageSize: 10),
          );
          final page = (result as ResultSuccess<Page<Medicine>>).value;
          return page.items.map((medicine) => medicine.id).toList();
        }

        expect(await searchIds('ALPHA'), <String>['med-a']);
        expect(await searchIds('betacillin'), <String>['med-b']);
        expect(await searchIds('BetaBrand'), <String>['med-b']);
        expect(await searchIds('  gamma  '), <String>['med-c']);
      },
    );

    test('returns an empty successful page when nothing matches', () async {
      final repository = buildRepository();

      final result = await repository.search(
        MedicineQuery(text: 'does-not-exist', pageSize: 10),
      );
      final page = (result as ResultSuccess<Page<Medicine>>).value;

      expect(page.items, isEmpty);
      expect(page.nextCursor, isNull);
    });

    test('rejects malformed cursors as a validation failure', () async {
      final repository = buildRepository();
      final beyondEnd = base64Url.encode(utf8.encode('medicine_search:v1:999'));

      for (final cursor in <String>['not-a-cursor', beyondEnd]) {
        final result = await repository.search(
          MedicineQuery(pageCursor: cursor, pageSize: 2),
        );

        expect(result, isA<ResultFailure<Page<Medicine>>>());
        final failure = (result as ResultFailure<Page<Medicine>>).failure;
        expect(failure.category, FailureCategory.validation);
        expect(failure.code, 'medicine_search.invalid_cursor');
      }
    });

    test(
      'maps malformed catalog records to a safe validation failure',
      () async {
        final repository = buildRepository(
          catalog: const <MedicineModel>[
            MedicineModel(
              id: 'med-broken',
              displayName: '   ',
              requiresPrescription: false,
            ),
          ],
        );

        final result = await repository.search(MedicineQuery(pageSize: 10));

        expect(result, isA<ResultFailure<Page<Medicine>>>());
        final failure = (result as ResultFailure<Page<Medicine>>).failure;
        expect(failure.category, FailureCategory.validation);
        expect(failure.code, 'medicine_search.invalid_catalog');
      },
    );

    test(
      'maps data-source failures without leaking infrastructure text',
      () async {
        final repository = MedicineRepositoryImpl(
          ThrowingMedicineLocalDataSource(),
        );

        final result = await repository.search(MedicineQuery(pageSize: 10));

        expect(result, isA<ResultFailure<Page<Medicine>>>());
        final failure = (result as ResultFailure<Page<Medicine>>).failure;
        expect(failure.category, FailureCategory.serviceUnavailable);
        expect(failure.code, 'medicine_search.unavailable');
        expect(failure.message, isNot(contains('raw transport')));
      },
    );
  });

  group('MedicineRepositoryImpl.getById', () {
    test('returns the matching medicine', () async {
      final repository = buildRepository();

      final result = await repository.getById('med-c');

      expect(result, isA<ResultSuccess<Medicine>>());
      final medicine = (result as ResultSuccess<Medicine>).value;
      expect(medicine.id, 'med-c');
      expect(medicine.displayName, 'Gamma 20 mg');
    });

    test('returns notFound for an unknown medicine', () async {
      final repository = buildRepository();

      final result = await repository.getById('unknown');

      expect(result, isA<ResultFailure<Medicine>>());
      final failure = (result as ResultFailure<Medicine>).failure;
      expect(failure.category, FailureCategory.notFound);
      expect(failure.code, 'medicine_search.not_found');
    });

    test('returns validation for a blank ID', () async {
      final repository = buildRepository();

      final result = await repository.getById('   ');

      expect(result, isA<ResultFailure<Medicine>>());
      final failure = (result as ResultFailure<Medicine>).failure;
      expect(failure.category, FailureCategory.validation);
    });

    test('maps data-source failures to serviceUnavailable', () async {
      final repository = MedicineRepositoryImpl(
        ThrowingMedicineLocalDataSource(),
      );

      final result = await repository.getById('med-a');

      expect(result, isA<ResultFailure<Medicine>>());
      final failure = (result as ResultFailure<Medicine>).failure;
      expect(failure.category, FailureCategory.serviceUnavailable);
    });
  });
}
