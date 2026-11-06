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
  });

  bool get isActif => statut == LotStatus.actif;
  bool get isCloture => statut == LotStatus.cloture;

  double get tauxMortalite {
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
  ];
}
