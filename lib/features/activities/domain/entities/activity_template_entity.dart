import 'package:equatable/equatable.dart';

enum Frequence {
  quotidienne,
  hebdomadaire,
  mensuelle;

  String get label => switch (this) {
    Frequence.quotidienne => 'Quotidienne',
    Frequence.hebdomadaire => 'Hebdomadaire',
    Frequence.mensuelle => 'Mensuelle',
  };

  static Frequence fromString(String value) => Frequence.values.firstWhere(
    (f) => f.name == value,
    orElse: () => Frequence.quotidienne,
  );
}

class RepetitionParams {
  final Frequence frequence;

  final List<int> joursSemaine;
  final DateTime? dateFin;

  const RepetitionParams({
    required this.frequence,
    this.joursSemaine = const [],
    this.dateFin,
  });
}

class ActivityTemplateEntity extends Equatable {
  final String id;
  final String type;
  final String titre;
  final String? lot;
  final String? emplacement;
  final String agentId;
  final String agentNom;

  final String heure;
  final Frequence frequence;
  final List<int> joursSemaine;
  final DateTime dateDebut;
  final DateTime? dateFin;
  final bool actif;

  final String libelleFrequence;
  final int nbOccurrences;

  const ActivityTemplateEntity({
    required this.id,
    required this.type,
    required this.titre,
    this.lot,
    this.emplacement,
    required this.agentId,
    required this.agentNom,
    required this.heure,
    required this.frequence,
    required this.joursSemaine,
    required this.dateDebut,
    this.dateFin,
    required this.actif,
    required this.libelleFrequence,
    required this.nbOccurrences,
  });

  bool get estTerminee {
    if (dateFin == null) return false;
    final aujourdhui = DateTime.now();
    return dateFin!.isBefore(
      DateTime(aujourdhui.year, aujourdhui.month, aujourdhui.day),
    );
  }

  @override
  List<Object?> get props => [
    id,
    type,
    titre,
    lot,
    emplacement,
    agentId,
    agentNom,
    heure,
    frequence,
    joursSemaine,
    dateDebut,
    dateFin,
    actif,
    libelleFrequence,
    nbOccurrences,
  ];
}

class ActivityTypeEntity extends Equatable {
  final String id;
  final String nom;
  final bool releveMorts;
  final bool relevePesee;
  final bool sortieAliment;
  final bool sortieProduit;

  const ActivityTypeEntity({
    required this.id,
    required this.nom,
    this.releveMorts = false,
    this.relevePesee = false,
    this.sortieAliment = false,
    this.sortieProduit = false,
  });

  @override
  List<Object?> get props => [
    id,
    nom,
    releveMorts,
    relevePesee,
    sortieAliment,
    sortieProduit,
  ];
}
