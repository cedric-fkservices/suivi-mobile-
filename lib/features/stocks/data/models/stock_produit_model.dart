import '../../../activities/data/models/activity_model.dart' show parseApiDate;

import '../../domain/entities/stock_produit_entity.dart';

class StockProduitModel extends StockProduitEntity {
  const StockProduitModel({
    required super.id,
    required super.nom,
    required super.categorie,
    required super.quantiteActuelle,
    required super.unite,
    required super.seuilAlerte,
    required super.fournisseur,
    required super.prixMoyenUnitaire,
    super.dateExpirationProche,
    required super.dateCreation,
    super.quantiteLisible,
    super.poidsUnitaireKg,
    super.parSite,
    super.arrivages,
  });

  factory StockProduitModel.fromJson(Map<String, dynamic> map) {
    return StockProduitModel(
      id: map['id']?.toString() ?? '',
      nom: map['nom'] as String? ?? '',
      categorie: CategorieProduit.fromString(
        map['categorie'] as String? ?? 'aliments',
      ),
      quantiteActuelle: (map['quantiteActuelle'] as num?)?.toDouble() ?? 0.0,
      unite: map['unite'] as String? ?? '',
      seuilAlerte: (map['seuilAlerte'] as num?)?.toDouble() ?? 0.0,
      fournisseur: map['fournisseur'] as String? ?? '',
      prixMoyenUnitaire: (map['prixMoyenUnitaire'] as num?)?.toDouble() ?? 0.0,
      dateExpirationProche: parseApiDate(map['dateExpirationProche']),
      dateCreation: parseApiDate(map['dateCreation']) ?? DateTime.now(),
      quantiteLisible: map['quantiteLisible'] as String? ?? '',
      poidsUnitaireKg: (map['poidsUnitaireKg'] as num?)?.toDouble(),
      parSite: (map['parSite'] as List<dynamic>? ?? const [])
          .map((p) => StockParSite.fromJson(p as Map<String, dynamic>))
          .toList(),
      arrivages: (map['arrivages'] as List<dynamic>? ?? const [])
          .map((a) => StockArrivage.fromJson(a as Map<String, dynamic>))
          .toList(),
    );
  }

  factory StockProduitModel.fromEntity(StockProduitEntity entity) {
    return StockProduitModel(
      id: entity.id,
      nom: entity.nom,
      categorie: entity.categorie,
      quantiteActuelle: entity.quantiteActuelle,
      unite: entity.unite,
      seuilAlerte: entity.seuilAlerte,
      fournisseur: entity.fournisseur,
      prixMoyenUnitaire: entity.prixMoyenUnitaire,
      dateExpirationProche: entity.dateExpirationProche,
      dateCreation: entity.dateCreation,
      quantiteLisible: entity.quantiteLisible,
      poidsUnitaireKg: entity.poidsUnitaireKg,
      parSite: entity.parSite,
      arrivages: entity.arrivages,
    );
  }
}
