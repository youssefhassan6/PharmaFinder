import '../../../../core/error/result.dart';
import '../entities/pharmacy.dart';
import '../entities/pharmacy_filters.dart';
import '../repositories/pharmacy_repository.dart';

/// Lists pharmacy organizations with optional text and active-status filtering.
final class ListPharmaciesUseCase {
  const ListPharmaciesUseCase(this._repository);

  final PharmacyRepository _repository;

  Future<Result<List<Pharmacy>>> call({
    String? searchText,
    bool activeOnly = false,
  }) async {
    final normalized = searchText?.trim();
    final filter = (normalized == null || normalized.isEmpty)
        ? null
        : PharmacyFilter(text: normalized);

    final result = await _repository.listPharmacies(filter: filter);
    return result.fold(
      onSuccess: (pharmacies) {
        final items = activeOnly
            ? pharmacies.where((pharmacy) => pharmacy.isActive).toList()
            : pharmacies;
        return ResultSuccess<List<Pharmacy>>(
          List<Pharmacy>.unmodifiable(items),
        );
      },
      onFailure: ResultFailure<List<Pharmacy>>.new,
    );
  }
}
