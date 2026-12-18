import '../../../../core/error/failure.dart';
import '../../../../shared/models/async_state.dart';
import '../../domain/entities/medicine.dart';

/// Immutable state for the medicine detail screen.
///
/// The loaded medicine follows the shared [AsyncState] convention while the
/// requested opaque ID is retained for retries and diagnostics.
final class MedicineDetailState {
  const MedicineDetailState({
    this.medicineId = '',
    this.result = const AsyncInitial<Medicine>(),
  });

  final String medicineId;
  final AsyncState<Medicine> result;

  Medicine? get medicine {
    final current = result;
    return current is AsyncSuccess<Medicine> ? current.data : null;
  }

  Failure? get failure {
    final current = result;
    return current is AsyncFailure<Medicine> ? current.failure : null;
  }

  bool get isLoading => result is AsyncLoading<Medicine>;

  bool get hasError => result is AsyncFailure<Medicine>;
}
