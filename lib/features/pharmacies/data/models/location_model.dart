import '../../domain/entities/location.dart';

/// Data transfer model for [Location].
final class LocationModel {
  const LocationModel({required this.latitude, required this.longitude});

  factory LocationModel.fromJson(Map<String, Object?> json) {
    final latitude = (json['latitude'] as num?)?.toDouble();
    final longitude = (json['longitude'] as num?)?.toDouble();
    if (latitude == null || longitude == null) {
      throw const FormatException('Location requires numeric latitude and longitude.');
    }
    return LocationModel(latitude: latitude, longitude: longitude);
  }

  factory LocationModel.fromEntity(Location entity) {
    return LocationModel(
      latitude: entity.latitude,
      longitude: entity.longitude,
    );
  }

  final double latitude;
  final double longitude;

  Location toEntity() => Location(latitude: latitude, longitude: longitude);

  Map<String, Object?> toJson() => <String, Object?>{
    'latitude': latitude,
    'longitude': longitude,
  };
}
