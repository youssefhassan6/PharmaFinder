import '../../domain/entities/pharmacy_branch.dart';
import 'location_model.dart';
import 'opening_hours_model.dart';

/// Data transfer model for [PharmacyBranch].
final class PharmacyBranchModel {
  const PharmacyBranchModel({
    required this.id,
    required this.pharmacyId,
    required this.displayName,
    required this.location,
    required this.addressLabel,
    this.phoneNumber,
    this.openingHours,
    required this.isActive,
  });

  factory PharmacyBranchModel.fromJson(Map<String, Object?> json) {
    final id = json['id'] as String?;
    final pharmacyId = json['pharmacyId'] as String?;
    final displayName = json['displayName'] as String?;
    final rawLocation = json['location'] as Map<Object?, Object?>?;
    final addressLabel = json['addressLabel'] as String?;
    final isActive = json['isActive'] as bool?;
    if (id == null ||
        pharmacyId == null ||
        displayName == null ||
        rawLocation == null ||
        addressLabel == null ||
        isActive == null) {
      throw const FormatException(
        'PharmacyBranch requires id, pharmacyId, displayName, location, addressLabel, and isActive.',
      );
    }

    final rawOpeningHours = json['openingHours'] as Map<Object?, Object?>?;
    return PharmacyBranchModel(
      id: id,
      pharmacyId: pharmacyId,
      displayName: displayName,
      location: LocationModel.fromJson(Map<String, Object?>.from(rawLocation)),
      addressLabel: addressLabel,
      phoneNumber: json['phoneNumber'] as String?,
      openingHours: rawOpeningHours == null
          ? null
          : OpeningHoursModel.fromJson(
              Map<String, Object?>.from(rawOpeningHours),
            ),
      isActive: isActive,
    );
  }

  factory PharmacyBranchModel.fromEntity(PharmacyBranch entity) {
    return PharmacyBranchModel(
      id: entity.id,
      pharmacyId: entity.pharmacyId,
      displayName: entity.displayName,
      location: LocationModel.fromEntity(entity.location),
      addressLabel: entity.addressLabel,
      phoneNumber: entity.phoneNumber,
      openingHours: entity.openingHours == null
          ? null
          : OpeningHoursModel.fromEntity(entity.openingHours!),
      isActive: entity.isActive,
    );
  }

  final String id;
  final String pharmacyId;
  final String displayName;
  final LocationModel location;
  final String addressLabel;
  final String? phoneNumber;
  final OpeningHoursModel? openingHours;
  final bool isActive;

  PharmacyBranch toEntity() {
    return PharmacyBranch(
      id: id,
      pharmacyId: pharmacyId,
      displayName: displayName,
      location: location.toEntity(),
      addressLabel: addressLabel,
      phoneNumber: phoneNumber,
      openingHours: openingHours?.toEntity(),
      isActive: isActive,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'pharmacyId': pharmacyId,
    'displayName': displayName,
    'location': location.toJson(),
    'addressLabel': addressLabel,
    if (phoneNumber != null) 'phoneNumber': phoneNumber,
    if (openingHours != null) 'openingHours': openingHours!.toJson(),
    'isActive': isActive,
  };
}
