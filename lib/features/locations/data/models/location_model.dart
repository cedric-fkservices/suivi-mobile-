import '../../../activities/data/models/activity_model.dart' show parseApiDate;
import '../../domain/entities/location_entity.dart';

class LocationModel extends LocationEntity {
  const LocationModel({
    required super.id,
    required super.nom,
    required super.type,
    required super.capaciteMax,
    required super.volumeMetresCubes,
    required super.description,
    required super.disponiblePourNouveauLot,
    required super.createdAt,
  });

  factory LocationModel.fromJson(Map<String, dynamic> json) {
    return LocationModel(
      id: json['id']?.toString() ?? '',
      nom: json['nom'] as String? ?? '',
      type: LocationType.fromString(json['type'] as String? ?? 'Bac'),
      capaciteMax: (json['capaciteMax'] as num?)?.toInt() ?? 0,
      volumeMetresCubes: (json['volumeMetresCubes'] as num?)?.toDouble() ?? 0.0,
      description: json['description'] as String? ?? '',
      disponiblePourNouveauLot:
          json['disponiblePourNouveauLot'] as bool? ?? true,
      createdAt: parseApiDate(json['createdAt']) ?? DateTime.now(),
    );
  }

  factory LocationModel.fromEntity(LocationEntity entity) {
    return LocationModel(
      id: entity.id,
      nom: entity.nom,
      type: entity.type,
      capaciteMax: entity.capaciteMax,
      volumeMetresCubes: entity.volumeMetresCubes,
      description: entity.description,
      disponiblePourNouveauLot: entity.disponiblePourNouveauLot,
      createdAt: entity.createdAt,
    );
  }
}
