import 'package:equatable/equatable.dart';

enum LocationType {
  bac,
  etang,
  batiment,
  enclos;

  static LocationType fromString(String value) {
    return LocationType.values.firstWhere(
      (t) => t.name == value,
      orElse: () => LocationType.bac,
    );
  }

  String get label {
    switch (this) {
      case LocationType.bac:
        return 'Bac';
      case LocationType.etang:
        return 'Étang';
      case LocationType.batiment:
        return 'Bâtiment';
      case LocationType.enclos:
        return 'Enclos';
    }
  }
}

class LocationEntity extends Equatable {
  final String id;
  final String nom;
  final LocationType type;
  final int capaciteMax;
  final double volumeMetresCubes;
  final String description;
  final bool disponiblePourNouveauLot;
  final DateTime createdAt;

  const LocationEntity({
    required this.id,
    required this.nom,
    required this.type,
    required this.capaciteMax,
    required this.volumeMetresCubes,
    required this.description,
    required this.disponiblePourNouveauLot,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [
    id,
    nom,
    type,
    capaciteMax,
    volumeMetresCubes,
    description,
    disponiblePourNouveauLot,
    createdAt,
  ];
}
