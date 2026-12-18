import '../../../../shared/models/async_state.dart';
import '../../domain/entities/medicine_availability_lookup.dart';
import '../../domain/usecases/get_branch_detail_use_case.dart';

/// Immutable UI state for viewing a branch and optional medicine availability.
final class BranchDetailState {
  const BranchDetailState({
    this.pharmacyBranchId = '',
    this.expectedPharmacyId,
    this.medicineId,
    this.status = const AsyncInitial<BranchDetail>(),
    this.availabilityLookupStatus,
  });

  final String pharmacyBranchId;
  final String? expectedPharmacyId;
  final String? medicineId;
  final AsyncState<BranchDetail> status;
  final AsyncState<MedicineAvailabilityLookup>? availabilityLookupStatus;

  BranchDetailState copyWith({
    String? pharmacyBranchId,
    String? expectedPharmacyId,
    String? medicineId,
    bool clearMedicineId = false,
    AsyncState<BranchDetail>? status,
    AsyncState<MedicineAvailabilityLookup>? availabilityLookupStatus,
    bool clearAvailabilityLookup = false,
  }) {
    return BranchDetailState(
      pharmacyBranchId: pharmacyBranchId ?? this.pharmacyBranchId,
      expectedPharmacyId: expectedPharmacyId ?? this.expectedPharmacyId,
      medicineId: clearMedicineId ? null : (medicineId ?? this.medicineId),
      status: status ?? this.status,
      availabilityLookupStatus: clearAvailabilityLookup
          ? null
          : (availabilityLookupStatus ?? this.availabilityLookupStatus),
    );
  }
}
