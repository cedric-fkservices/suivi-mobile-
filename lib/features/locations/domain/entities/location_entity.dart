import 'package:equatable/equatable.dart';

class LocationType extends Equatable {
  const LocationType(this.nom);

  final String nom;

  String get label => nom;

  String get name => nom;

  bool get isBac => _normalise(nom) == 'bac';

  bool get isBatiment => _normalise(nom) == 'batiment';

  static LocationType fromString(String value) => LocationType(value);

  static String _normalise(String valeur) {
    const accents = {
      'à': 'a',
      'â': 'a',
      'é': 'e',
      'è': 'e',
      'ê': 'e',
      'î': 'i',
      'ô': 'o',
      'û': 'u',
    };
    final minuscule = valeur.trim().toLowerCase();
    return minuscule.split('').map((c) => accents[c] ?? c).join();
  }

  @override
  List<Object?> get props => [nom];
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
