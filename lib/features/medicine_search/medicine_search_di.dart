import 'package:get_it/get_it.dart';

import 'data/datasources/medicine_local_data_source.dart';
import 'data/repositories/medicine_repository_impl.dart';
import 'domain/repositories/medicine_repository.dart';
import 'domain/usecases/get_medicine_by_id.dart';
import 'domain/usecases/search_medicines.dart';
import 'presentation/cubit/medicine_detail_cubit.dart';
import 'presentation/cubit/medicine_search_cubit.dart';

/// Registers the medicine search feature with the application container.
///
/// The composition root decides when to call this. Registration is idempotent
/// so tests and demo entry points can call it safely.
void registerMedicineSearchFeature(GetIt getIt) {
  if (!getIt.isRegistered<MedicineLocalDataSource>()) {
    getIt.registerLazySingleton<MedicineLocalDataSource>(
      InMemoryMedicineLocalDataSource.new,
    );
  }

  if (!getIt.isRegistered<MedicineRepository>()) {
    getIt.registerLazySingleton<MedicineRepository>(
      () => MedicineRepositoryImpl(getIt<MedicineLocalDataSource>()),
    );
  }

  if (!getIt.isRegistered<SearchMedicines>()) {
    getIt.registerLazySingleton<SearchMedicines>(
      () => SearchMedicines(getIt<MedicineRepository>()),
    );
  }

  if (!getIt.isRegistered<GetMedicineById>()) {
    getIt.registerLazySingleton<GetMedicineById>(
      () => GetMedicineById(getIt<MedicineRepository>()),
    );
  }

  if (!getIt.isRegistered<MedicineSearchCubit>()) {
    getIt.registerFactory<MedicineSearchCubit>(
      () => MedicineSearchCubit(searchMedicines: getIt<SearchMedicines>()),
    );
  }

  if (!getIt.isRegistered<MedicineDetailCubit>()) {
    getIt.registerFactory<MedicineDetailCubit>(
      () => MedicineDetailCubit(getMedicineById: getIt<GetMedicineById>()),
    );
  }
}
