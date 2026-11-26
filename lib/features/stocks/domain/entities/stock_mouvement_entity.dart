import 'package:equatable/equatable.dart';

enum TypeMouvement {
  entree,
  sortie;

  static TypeMouvement fromString(String value) {
    return TypeMouvement.values.firstWhere(
      (t) => t.name == value,
      orElse: () => TypeMouvement.entree,
    );
  }
}

class StockMouvementEntity extends Equatable {
  final String id;
  final String produitId;
  final TypeMouvement type;
  final double quantite;
  final double? prixUnitaire;
  final String? numeroLotFournisseur;
  final DateTime? dateExpiration;
  final String? lotDestinataireId;
  final String? motif;
  final DateTime dateMouvement;
  final String auteurId;
  final String? site;
  final bool transfert;
  final String? libelle;

  const StockMouvementEntity({
    required this.id,
    required this.produitId,
    required this.type,
    required this.quantite,
    this.prixUnitaire,
    this.numeroLotFournisseur,
    this.dateExpiration,
    this.lotDestinataireId,
    this.motif,
    required this.dateMouvement,
    required this.auteurId,
    this.site,
    this.transfert = false,
    this.libelle,
  });

  bool get estEntree => type == TypeMouvement.entree;
  bool get estSortie => type == TypeMouvement.sortie;

  @override
  List<Object?> get props => [
    id,
    produitId,
    type,
    quantite,
    prixUnitaire,
    numeroLotFournisseur,
    dateExpiration,
    lotDestinataireId,
    motif,
    dateMouvement,
    auteurId,
    site,
    transfert,
    libelle,
  ];
}
