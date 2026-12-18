import '../../domain/entities/medicine_availability.dart';

/// Data transfer model for [MedicineAvailability].
///
/// Normalizes all timestamps to UTC at the data boundary.
final class MedicineAvailabilityModel {
  const MedicineAvailabilityModel({
    required this.medicineId,
    required this.pharmacyBranchId,
    required this.status,
    required this.observedAt,
    this.validUntil,
    this.lastUpdatedAt,
  });

  factory MedicineAvailabilityModel.fromJson(Map<String, Object?> json) {
    final medicineId = json['medicineId'] as String?;
    final pharmacyBranchId = json['pharmacyBranchId'] as String?;
    final statusName = json['status'] as String?;
    final observedAtRaw = json['observedAt'] as String?;
    if (medicineId == null ||
        pharmacyBranchId == null ||
        statusName == null ||
        observedAtRaw == null) {
      throw const FormatException(
        'MedicineAvailability requires medicineId, pharmacyBranchId, status, and observedAt.',
      );
    }

    final status = MedicineAvailabilityStatus.values.firstWhere(
      (item) => item.name == statusName,
      orElse: () =>
          throw FormatException('Unknown availability status: $statusName'),
    );

    final validUntilRaw = json['validUntil'] as String?;
    final lastUpdatedAtRaw = json['lastUpdatedAt'] as String?;

    return MedicineAvailabilityModel(
      medicineId: medicineId,
      pharmacyBranchId: pharmacyBranchId,
      status: status,
      observedAt: _parseRequiredUtc(observedAtRaw, 'observedAt'),
      validUntil: validUntilRaw == null
          ? null
          : _parseRequiredUtc(validUntilRaw, 'validUntil'),
      lastUpdatedAt: lastUpdatedAtRaw == null
          ? null
          : _parseRequiredUtc(lastUpdatedAtRaw, 'lastUpdatedAt'),
    );
  }

  factory MedicineAvailabilityModel.fromEntity(MedicineAvailability entity) {
    return MedicineAvailabilityModel(
      medicineId: entity.medicineId,
      pharmacyBranchId: entity.pharmacyBranchId,
      status: entity.status,
      observedAt: entity.observedAt.toUtc(),
      validUntil: entity.validUntil?.toUtc(),
      lastUpdatedAt: entity.lastUpdatedAt?.toUtc(),
    );
  }

  final String medicineId;
  final String pharmacyBranchId;
  final MedicineAvailabilityStatus status;
  final DateTime observedAt;
  final DateTime? validUntil;
  final DateTime? lastUpdatedAt;

  MedicineAvailability toEntity() {
    return MedicineAvailability(
      medicineId: medicineId,
      pharmacyBranchId: pharmacyBranchId,
      status: status,
      observedAt: observedAt.toUtc(),
      validUntil: validUntil?.toUtc(),
      lastUpdatedAt: lastUpdatedAt?.toUtc(),
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'medicineId': medicineId,
    'pharmacyBranchId': pharmacyBranchId,
    'status': status.name,
    'observedAt': observedAt.toUtc().toIso8601String(),
    if (validUntil != null) 'validUntil': validUntil!.toUtc().toIso8601String(),
    if (lastUpdatedAt != null)
      'lastUpdatedAt': lastUpdatedAt!.toUtc().toIso8601String(),
  };
}

final RegExp _timezoneSuffixPattern = RegExp(r'(Z|[+-]\d{2}:\d{2})$');

DateTime _parseRequiredUtc(String raw, String field) {
  if (!_timezoneSuffixPattern.hasMatch(raw.trim())) {
    throw FormatException('Timestamp for $field must include timezone offset.');
  }
  return DateTime.parse(raw).toUtc();
}
