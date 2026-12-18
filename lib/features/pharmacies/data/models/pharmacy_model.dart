import '../../domain/entities/pharmacy.dart';

/// Data transfer model for [Pharmacy].
final class PharmacyModel {
  const PharmacyModel({
    required this.id,
    required this.displayName,
    this.description,
    required this.isActive,
  });

  factory PharmacyModel.fromJson(Map<String, Object?> json) {
    final id = json['id'] as String?;
    final displayName = json['displayName'] as String?;
    final isActive = json['isActive'] as bool?;
    if (id == null || displayName == null || isActive == null) {
      throw const FormatException(
        'Pharmacy requires id, displayName, and isActive.',
      );
    }
    return PharmacyModel(
      id: id,
      displayName: displayName,
      description: json['description'] as String?,
      isActive: isActive,
    );
  }

  factory PharmacyModel.fromEntity(Pharmacy entity) {
    return PharmacyModel(
      id: entity.id,
      displayName: entity.displayName,
      description: entity.description,
      isActive: entity.isActive,
    );
  }

  final String id;
  final String displayName;
  final String? description;
  final bool isActive;

  Pharmacy toEntity() {
    return Pharmacy(
      id: id,
      displayName: displayName,
      description: description,
      isActive: isActive,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'displayName': displayName,
    if (description != null) 'description': description,
    'isActive': isActive,
  };
}
