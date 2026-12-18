import '../../domain/entities/medicine.dart';

/// Data-layer representation of a medicine catalog record.
///
/// The model exists so a future remote/local source can translate its own
/// representation into a domain [Medicine] at the repository boundary. It must
/// not leak into presentation code.
final class MedicineModel {
  const MedicineModel({
    required this.id,
    required this.displayName,
    this.genericName,
    this.brandName,
    this.strength,
    this.dosageForm,
    this.description,
    required this.requiresPrescription,
  });

  final String id;
  final String displayName;
  final String? genericName;
  final String? brandName;
  final String? strength;
  final String? dosageForm;
  final String? description;
  final bool requiresPrescription;

  /// Converts this record into the shared domain entity.
  ///
  /// Domain invariants are enforced by [Medicine]; malformed fixture records
  /// therefore surface as an [ArgumentError] that the repository maps to a
  /// validation failure.
  Medicine toDomain() {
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
}
