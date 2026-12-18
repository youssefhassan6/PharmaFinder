import 'dart:async';

import 'package:pharma_finder/core/error/failure.dart';
import 'package:pharma_finder/core/error/result.dart';
import 'package:pharma_finder/features/medicine_search/data/datasources/medicine_local_data_source.dart';
import 'package:pharma_finder/features/medicine_search/data/models/medicine_model.dart';
import 'package:pharma_finder/features/medicine_search/domain/entities/medicine.dart';
import 'package:pharma_finder/features/medicine_search/domain/entities/medicine_query.dart';
import 'package:pharma_finder/features/medicine_search/domain/repositories/medicine_repository.dart';

Medicine buildMedicine({
  required String id,
  required String displayName,
  String? genericName,
  String? brandName,
  String? strength,
  String? dosageForm,
  String? description,
  bool requiresPrescription = false,
}) {
  return Medicine(
    id: id,
    displayName: displayName,
    genericName: genericName,
    brandName: brandName,
    strength: strength,
    dosageForm: dosageForm,
    description: description,
    requiresPrescription: requiresPrescription,
  );
}

List<Medicine> buildMedicineList() => <Medicine>[
  buildMedicine(
    id: 'med-paracetamol',
    displayName: 'Paracetamol 500 mg',
    genericName: 'Paracetamol',
    strength: '500 mg',
    dosageForm: 'Tablet',
    description: 'Pain and fever relief.',
  ),
  buildMedicine(
    id: 'med-amoxicillin',
    displayName: 'Amoxicillin 500 mg',
    genericName: 'Amoxicillin',
    strength: '500 mg',
    dosageForm: 'Capsule',
    description: 'Antibiotic.',
    requiresPrescription: true,
  ),
  buildMedicine(
    id: 'med-cetirizine',
    displayName: 'Cetirizine 10 mg',
    genericName: 'Cetirizine',
    strength: '10 mg',
    dosageForm: 'Tablet',
    description: 'Antihistamine.',
  ),
];

const List<MedicineModel> testCatalog = <MedicineModel>[
  MedicineModel(
    id: 'med-b',
    displayName: 'Beta 10 mg',
    genericName: 'Betacillin',
    brandName: 'BetaBrand',
    strength: '10 mg',
    dosageForm: 'Tablet',
    requiresPrescription: false,
  ),
  MedicineModel(
    id: 'med-a',
    displayName: 'Alpha 5 mg',
    genericName: 'Alphacillin',
    strength: '5 mg',
    dosageForm: 'Tablet',
    requiresPrescription: false,
  ),
  MedicineModel(
    id: 'med-c',
    displayName: 'Gamma 20 mg',
    genericName: 'Gammacillin',
    strength: '20 mg',
    dosageForm: 'Capsule',
    requiresPrescription: true,
  ),
];

typedef SearchHandler =
    Future<Result<Page<Medicine>>> Function(MedicineQuery query);
typedef GetByIdHandler = Future<Result<Medicine>> Function(String medicineId);

/// Repository double that records calls and delegates to optional handlers.
final class RecordingMedicineRepository implements MedicineRepository {
  RecordingMedicineRepository({this.onSearch, this.onGetById});

  final SearchHandler? onSearch;
  final GetByIdHandler? onGetById;

  final List<MedicineQuery> queries = <MedicineQuery>[];
  final List<String> requestedIds = <String>[];

  @override
  Future<Result<Page<Medicine>>> search(MedicineQuery query) {
    queries.add(query);
    return onSearch?.call(query) ??
        Future<Result<Page<Medicine>>>.value(
          ResultSuccess<Page<Medicine>>(
            Page<Medicine>(items: buildMedicineList()),
          ),
        );
  }

  @override
  Future<Result<Medicine>> getById(String medicineId) {
    requestedIds.add(medicineId);
    return onGetById?.call(medicineId) ??
        Future<Result<Medicine>>.value(
          ResultSuccess<Medicine>(
            buildMedicine(id: medicineId, displayName: 'Medicine $medicineId'),
          ),
        );
  }
}

/// Repository double whose searches complete only when the test decides.
final class ControlledMedicineRepository implements MedicineRepository {
  final List<MedicineQuery> queries = <MedicineQuery>[];
  final List<String> requestedIds = <String>[];
  final List<Completer<Result<Page<Medicine>>>> _pending =
      <Completer<Result<Page<Medicine>>>>[];
  final List<Completer<Result<Medicine>>> _pendingGetById =
      <Completer<Result<Medicine>>>[];

  @override
  Future<Result<Page<Medicine>>> search(MedicineQuery query) {
    queries.add(query);
    final completer = Completer<Result<Page<Medicine>>>();
    _pending.add(completer);
    return completer.future;
  }

  void completeSearch(int index, Result<Page<Medicine>> result) {
    _pending[index].complete(result);
  }

  @override
  Future<Result<Medicine>> getById(String medicineId) {
    requestedIds.add(medicineId);
    final completer = Completer<Result<Medicine>>();
    _pendingGetById.add(completer);
    return completer.future;
  }

  void completeGetById(int index, Result<Medicine> result) {
    _pendingGetById[index].complete(result);
  }
}

/// Local source that simulates an infrastructure failure.
final class ThrowingMedicineLocalDataSource implements MedicineLocalDataSource {
  @override
  Future<List<MedicineModel>> fetchCatalog() async {
    throw Exception('raw transport detail that must not leak');
  }
}

const Failure testNetworkFailure = Failure(
  'The network is unavailable.',
  code: 'test.network',
  category: FailureCategory.network,
);
