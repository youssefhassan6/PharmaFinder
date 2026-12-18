import '../../../../shared/models/async_state.dart';
import '../../domain/entities/pharmacy.dart';

/// Immutable UI state for the pharmacies directory screen.
final class PharmacyListState {
  const PharmacyListState({
    this.status = const AsyncInitial<List<Pharmacy>>(),
    this.searchQuery = '',
    this.activeOnly = false,
  });

  final AsyncState<List<Pharmacy>> status;
  final String searchQuery;
  final bool activeOnly;

  PharmacyListState copyWith({
    AsyncState<List<Pharmacy>>? status,
    String? searchQuery,
    bool? activeOnly,
  }) {
    return PharmacyListState(
      status: status ?? this.status,
      searchQuery: searchQuery ?? this.searchQuery,
      activeOnly: activeOnly ?? this.activeOnly,
    );
  }
}
