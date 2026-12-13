import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:pharma_finder/core/error/result.dart';
import 'package:pharma_finder/features/medicine_search/data/datasources/medicine_local_data_source.dart';
import 'package:pharma_finder/features/medicine_search/data/repositories/medicine_repository_impl.dart';
import 'package:pharma_finder/features/medicine_search/domain/entities/medicine.dart';
import 'package:pharma_finder/features/medicine_search/domain/repositories/medicine_repository.dart';
import 'package:pharma_finder/features/medicine_search/domain/usecases/get_medicine_by_id.dart';
import 'package:pharma_finder/features/medicine_search/domain/usecases/search_medicines.dart';
import 'package:pharma_finder/features/medicine_search/medicine_search_di.dart';
import 'package:pharma_finder/features/medicine_search/presentation/cubit/medicine_detail_cubit.dart';
import 'package:pharma_finder/features/medicine_search/presentation/cubit/medicine_search_cubit.dart';

void main() {
  test('registers the feature and resolves a working demo search', () async {
    final getIt = GetIt.asNewInstance();
    addTearDown(() => getIt.reset());

    registerMedicineSearchFeature(getIt);
    registerMedicineSearchFeature(getIt);

    expect(
      getIt<MedicineLocalDataSource>(),
      isA<InMemoryMedicineLocalDataSource>(),
    );
    expect(getIt<MedicineRepository>(), isA<MedicineRepositoryImpl>());
    expect(getIt<GetMedicineById>(), isA<GetMedicineById>());

    final result = await getIt<SearchMedicines>()(text: 'paracetamol');

    expect(result, isA<ResultSuccess<Page<Medicine>>>());
    final page = (result as ResultSuccess<Page<Medicine>>).value;
    expect(page.items, isNotEmpty);
    expect(page.items.single.displayName, contains('Paracetamol'));

    final firstCubit = getIt<MedicineSearchCubit>();
    final secondCubit = getIt<MedicineSearchCubit>();
    expect(identical(firstCubit, secondCubit), isFalse);
    await firstCubit.close();
    await secondCubit.close();

    final firstDetail = getIt<MedicineDetailCubit>();
    final secondDetail = getIt<MedicineDetailCubit>();
    expect(identical(firstDetail, secondDetail), isFalse);
    await firstDetail.close();
    await secondDetail.close();
  });
}
