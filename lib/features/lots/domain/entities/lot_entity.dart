import 'package:equatable/equatable.dart';

enum LotStatus {
  actif,
  cloture;

  static LotStatus fromString(String value) {
    return LotStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => LotStatus.actif,
    );
  }
}

class LotEnfant extends Equatable {
  final String id;
  final String nom;
  final String emplacementNom;
  final int effectifInitial;
  final int effectifActuel;
  final LotStatus statut;

  const LotEnfant({
    required this.id,
    required this.nom,
    required this.emplacementNom,
    required this.effectifInitial,
    required this.effectifActuel,
    required this.statut,
  });

  @override
  List<Object?> get props => [
    id,
    nom,
    emplacementNom,
    effectifInitial,
    effectifActuel,
    statut,
  ];
}

class LotAffectation extends Equatable {
  final String id;
  final String emplacementId;
  final String emplacementNom;
  final int effectifInitial;
  final int effectifActuel;

  const LotAffectation({
    required this.id,
    required this.emplacementId,
    required this.emplacementNom,
    required this.effectifInitial,
    required this.effectifActuel,
  });

  @override
  List<Object?> get props => [
    id,
    emplacementId,
    emplacementNom,
    effectifInitial,
    effectifActuel,
  ];
}

class LotEntity extends Equatable {
  final String id;
  final String code;
  final String filiere;
  final String espece;
  final String emplacementId;
  final String emplacementNom;
  final int effectifInitial;
  final int effectifActuel;

  final int effectifTransfere;
  final DateTime dateDebut;
  final double poidsMoyenInitial;
  final String fournisseur;
  final double coutAchatFcfa;
  final LotStatus statut;
  final DateTime dateCreation;
  final DateTime? dateCloture;
  final String? parentId;
  final String? parentNom;
  final DateTime? calibreLe;
  final List<LotEnfant> enfants;
  final List<LotAffectation> affectations;
  final int effectifNonAffecte;

  /// Mortalité calculée par le serveur : elle repart à zéro après chaque calibrage.
  final double? tauxMortaliteServeur;

  const LotEntity({
    required this.id,
    required this.code,
    required this.filiere,
    required this.espece,
    required this.emplacementId,
    required this.emplacementNom,
    required this.effectifInitial,
    required this.effectifActuel,
    this.effectifTransfere = 0,
    required this.dateDebut,
    required this.poidsMoyenInitial,
    required this.fournisseur,
    required this.coutAchatFcfa,
    required this.statut,
    required this.dateCreation,
    this.dateCloture,
    this.parentId,
    this.parentNom,
    this.calibreLe,
    this.enfants = const [],
    this.affectations = const [],
    this.effectifNonAffecte = 0,
    this.tauxMortaliteServeur,
  });

  bool get isActif => statut == LotStatus.actif;
  bool get isCloture => statut == LotStatus.cloture;

  double get tauxMortalite {
    if (tauxMortaliteServeur != null) return tauxMortaliteServeur!;
    if (effectifInitial == 0) return 0;
    final pertes = effectifInitial - effectifActuel - effectifTransfere;
    return (pertes < 0 ? 0 : pertes) / effectifInitial * 100;
  }

  @override
  List<Object?> get props => [
    id,
    code,
    filiere,
    espece,
    emplacementId,
    emplacementNom,
    effectifInitial,
    effectifActuel,
    effectifTransfere,
    dateDebut,
    poidsMoyenInitial,
    fournisseur,
    coutAchatFcfa,
    statut,
    dateCreation,
    dateCloture,
    parentId,
    parentNom,
    calibreLe,
    enfants,
    affectations,
    effectifNonAffecte,
    tauxMortaliteServeur,
  ];
}
