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

/// Unités proposées à la création d'un produit (liste déroulante, comme sur le web). Un sac pèse 25 kg par défaut.
const unitesProduit = <String, String>{
  'sac': 'Sac',
  'kg': 'Kilogramme (kg)',
  'g': 'Gramme (g)',
  'L': 'Litre (L)',
  'flacon': 'Flacon',
  'bidon': 'Bidon',
  'boîte': 'Boîte',
  'unité': 'Unité (pièce)',
};

const poidsSacParDefautKg = 25.0;

/// Quantité d'un produit sur un site de l'exploitation.
class StockParSite extends Equatable {
  const StockParSite({
    required this.siteId,
    required this.site,
    required this.quantite,
    required this.quantiteLisible,
  });

  final String siteId;
  final String site;
  final double quantite;
  final String quantiteLisible;

  factory StockParSite.fromJson(Map<String, dynamic> m) => StockParSite(
    siteId: m['siteId']?.toString() ?? '',
    site: m['site'] as String? ?? '',
    quantite: (m['quantite'] as num?)?.toDouble() ?? 0,
    quantiteLisible: m['quantiteLisible'] as String? ?? '',
  );

  @override
  List<Object?> get props => [siteId, site, quantite, quantiteLisible];
}

/// Un achat encore en stock : son site, ce qui reste et sa date de péremption.
class StockArrivage extends Equatable {
  const StockArrivage({
    required this.id,
    required this.site,
    required this.quantiteLisible,
    this.dateExpiration,
    required this.perimeBientot,
    this.dateReception,
    this.prixUnitaire,
  });

  final String id;
  final String site;
  final String quantiteLisible;
  final DateTime? dateExpiration;
  final bool perimeBientot;
  final DateTime? dateReception;
  final double? prixUnitaire;

  factory StockArrivage.fromJson(Map<String, dynamic> m) => StockArrivage(
    id: m['id']?.toString() ?? '',
    site: m['site'] as String? ?? '',
    quantiteLisible: m['quantiteLisible'] as String? ?? '',
    dateExpiration: DateTime.tryParse(m['dateExpiration'] as String? ?? ''),
    perimeBientot: m['perimeBientot'] as bool? ?? false,
    dateReception: DateTime.tryParse(m['dateReception'] as String? ?? '')
        ?.toLocal(),
    prixUnitaire: (m['prixUnitaire'] as num?)?.toDouble(),
  );

  @override
  List<Object?> get props => [
    id,
    site,
    quantiteLisible,
    dateExpiration,
    perimeBientot,
    dateReception,
    prixUnitaire,
  ];
}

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
  final String quantiteLisible;
  final double? poidsUnitaireKg;
  final List<StockParSite> parSite;
  final List<StockArrivage> arrivages;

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
    this.quantiteLisible = '',
    this.poidsUnitaireKg,
    this.parSite = const [],
    this.arrivages = const [],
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
    quantiteLisible,
    poidsUnitaireKg,
    parSite,
    arrivages,
  ];
}
