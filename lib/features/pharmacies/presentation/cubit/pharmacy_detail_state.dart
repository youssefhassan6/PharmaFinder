import '../../../../shared/models/async_state.dart';
import '../../domain/entities/pharmacy_branch.dart';
import '../../domain/usecases/get_pharmacy_detail_use_case.dart';

/// Immutable UI state for viewing a pharmacy organization and its branches.
final class PharmacyDetailState {
  const PharmacyDetailState({
    this.pharmacyId = '',
    this.status = const AsyncInitial<PharmacyDetail>(),
    this.branchQuery = '',
    this.activeBranchesOnly = false,
  });

  final String pharmacyId;
  final AsyncState<PharmacyDetail> status;
  final String branchQuery;
  final bool activeBranchesOnly;

  /// Branches filtered by the current [branchQuery] and [activeBranchesOnly].
  List<PharmacyBranch> get filteredBranches {
    final currentStatus = status;
    if (currentStatus is! AsyncSuccess<PharmacyDetail>) {
      return const <PharmacyBranch>[];
    }

    final normalizedQuery = branchQuery.trim().toLowerCase();
    return currentStatus.data.branches.where((branch) {
      if (activeBranchesOnly && !branch.isActive) {
        return false;
      }
      if (normalizedQuery.isEmpty) {
        return true;
      }
      return branch.displayName.toLowerCase().contains(normalizedQuery) ||
          branch.addressLabel.toLowerCase().contains(normalizedQuery);
    }).toList();
  }

  PharmacyDetailState copyWith({
    String? pharmacyId,
    AsyncState<PharmacyDetail>? status,
    String? branchQuery,
    bool? activeBranchesOnly,
  }) {
    return PharmacyDetailState(
      pharmacyId: pharmacyId ?? this.pharmacyId,
      status: status ?? this.status,
      branchQuery: branchQuery ?? this.branchQuery,
      activeBranchesOnly: activeBranchesOnly ?? this.activeBranchesOnly,
    );
  }
}
