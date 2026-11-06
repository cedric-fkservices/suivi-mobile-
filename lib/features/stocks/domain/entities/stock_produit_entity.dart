import 'package:equatable/equatable.dart';

enum CategorieProduit {
  aliments,
  veterinaire,
  materiel;

  static CategorieProduit fromString(String value) {
    return CategorieProduit.values.firstWhere(
      (c) => c.name == value,
      orElse: () => CategorieProduit.aliments,
    );
  }

  String get label {
    switch (this) {
      case CategorieProduit.aliments:
        return 'Aliments';
      case CategorieProduit.veterinaire:
        return 'Vétérinaire';
      case CategorieProduit.materiel:
        return 'Matériel';
    }
  }
}

enum NiveauAlerte { normal, bas, critique }

class StockProduitEntity extends Equatable {
  final String id;
  final String nom;
  final CategorieProduit categorie;
  final double quantiteActuelle;
  final String unite;
  final double seuilAlerte;
  final String fournisseur;
  final double prixMoyenUnitaire;
  final DateTime? dateExpirationProche;
  final DateTime dateCreation;

  const StockProduitEntity({
    required this.id,
    required this.nom,
    required this.categorie,
    required this.quantiteActuelle,
    required this.unite,
    required this.seuilAlerte,
    required this.fournisseur,
    required this.prixMoyenUnitaire,
    this.dateExpirationProche,
    required this.dateCreation,
  });

  bool get estSousLeSeuil => quantiteActuelle < seuilAlerte;

  NiveauAlerte get niveauAlerte {
    if (quantiteActuelle < seuilAlerte * 0.5) return NiveauAlerte.critique;
    if (quantiteActuelle < seuilAlerte) return NiveauAlerte.bas;
    return NiveauAlerte.normal;
  }

  bool get estPerissableBientot {
    if (dateExpirationProche == null) return false;
    final joursRestants = dateExpirationProche!
        .difference(DateTime.now())
        .inDays;
    return joursRestants <= 30;
  }

  @override
  List<Object?> get props => [
    id,
    nom,
    categorie,
    quantiteActuelle,
    unite,
    seuilAlerte,
    fournisseur,
    prixMoyenUnitaire,
    dateExpirationProche,
    dateCreation,
  ];
}
