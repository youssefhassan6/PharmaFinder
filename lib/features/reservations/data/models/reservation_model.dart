import '../../domain/entities/reservation.dart';

/// Data-layer representation of a reservation.
///
/// Keeping the conversion here means a future backend DTO can replace this
/// model without changing the domain entity or presentation layer.
final class ReservationModel {
  const ReservationModel({
    required this.id,
    required this.userId,
    required this.medicineId,
    required this.pharmacyBranchId,
    required this.requestedQuantity,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.expiresAt,
    this.cancelledAt,
    this.rejectionReason,
    this.rejectedAt,
    this.completedAt,
    this.confirmedAt,
  });

  factory ReservationModel.fromEntity(Reservation reservation) {
    return ReservationModel(
      id: reservation.id,
      userId: reservation.userId,
      medicineId: reservation.medicineId,
      pharmacyBranchId: reservation.pharmacyBranchId,
      requestedQuantity: reservation.requestedQuantity,
      status: reservation.status,
      createdAt: reservation.createdAt,
      updatedAt: reservation.updatedAt,
      expiresAt: reservation.expiresAt,
      cancelledAt: reservation.cancelledAt,
      rejectionReason: reservation.rejectionReason,
      rejectedAt: reservation.rejectedAt,
      completedAt: reservation.completedAt,
      confirmedAt: reservation.confirmedAt,
    );
  }

  final String id;
  final String userId;
  final String medicineId;
  final String pharmacyBranchId;
  final int requestedQuantity;
  final ReservationStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? expiresAt;
  final DateTime? cancelledAt;
  final String? rejectionReason;
  final DateTime? rejectedAt;
  final DateTime? completedAt;
  final DateTime? confirmedAt;

  Reservation toEntity() {
    return Reservation(
      id: id,
      userId: userId,
      medicineId: medicineId,
      pharmacyBranchId: pharmacyBranchId,
      requestedQuantity: requestedQuantity,
      status: status,
      createdAt: createdAt,
      updatedAt: updatedAt,
      expiresAt: expiresAt,
      cancelledAt: cancelledAt,
      rejectionReason: rejectionReason,
      rejectedAt: rejectedAt,
      completedAt: completedAt,
      confirmedAt: confirmedAt,
    );
  }
}
