import 'package:equatable/equatable.dart';

class Avance {
  const Avance(this.minutes, this.libelle);

  final int minutes;
  final String libelle;
}

const avancesRappel = [
  Avance(0, "À l'heure prévue"),
  Avance(15, '15 minutes avant'),
  Avance(30, '30 minutes avant'),
  Avance(60, '1 heure avant'),
  Avance(120, '2 heures avant'),
  Avance(1440, 'La veille, à la même heure'),
];

class RappelEntity extends Equatable {
  const RappelEntity({
    required this.id,
    required this.titre,
    required this.message,
    required this.dateHeure,
    required this.avanceMinutes,
    required this.emplacementIds,
    required this.emplacementNoms,
    required this.envoye,
  });

  factory RappelEntity.fromJson(Map<String, dynamic> json) => RappelEntity(
    id: json['id'].toString(),
    titre: json['titre'] as String,
    message: json['message'] as String?,
    dateHeure: DateTime.parse(json['dateHeure'] as String).toLocal(),
    avanceMinutes: (json['avanceMinutes'] as num).toInt(),
    emplacementIds: (json['emplacementIds'] as List<dynamic>)
        .map((id) => id.toString())
        .toList(),
    emplacementNoms: (json['emplacementNoms'] as List<dynamic>)
        .map((nom) => nom.toString())
        .toList(),
    envoye: json['envoye'] as bool? ?? false,
  );

  final String id;
  final String titre;
  final String? message;
  final DateTime dateHeure;
  final int avanceMinutes;
  final List<String> emplacementIds;
  final List<String> emplacementNoms;
  final bool envoye;

  String get avanceLibelle => avancesRappel
      .firstWhere(
        (a) => a.minutes == avanceMinutes,
        orElse: () => avancesRappel.first,
      )
      .libelle;

  @override
  List<Object?> get props => [
    id,
    titre,
    message,
    dateHeure,
    avanceMinutes,
    emplacementIds,
    emplacementNoms,
    envoye,
  ];
}
