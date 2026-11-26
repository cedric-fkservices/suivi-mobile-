import '../../../activities/data/models/activity_model.dart' show parseApiDate;

import '../../domain/entities/stock_mouvement_entity.dart';

class StockMouvementModel extends StockMouvementEntity {
  const StockMouvementModel({
    required super.id,
    required super.produitId,
    required super.type,
    required super.quantite,
    super.prixUnitaire,
    super.numeroLotFournisseur,
    super.dateExpiration,
    super.lotDestinataireId,
    super.motif,
    required super.dateMouvement,
    required super.auteurId,
    super.site,
    super.transfert,
    super.libelle,
  });

  factory StockMouvementModel.fromJson(Map<String, dynamic> map) {
    return StockMouvementModel(
      id: map['id']?.toString() ?? '',
      produitId: map['produitId']?.toString() ?? '',
      type: TypeMouvement.fromString(map['type'] as String? ?? 'entree'),
      quantite: (map['quantite'] as num?)?.toDouble() ?? 0.0,
      prixUnitaire: (map['prixUnitaire'] as num?)?.toDouble(),
      numeroLotFournisseur: map['numeroLotFournisseur'] as String?,
      dateExpiration: parseApiDate(map['dateExpiration']),
      lotDestinataireId: map['lotDestinataireId']?.toString(),
      motif: map['motif'] as String?,
      dateMouvement: parseApiDate(map['dateMouvement']) ?? DateTime.now(),
      auteurId: map['auteurId']?.toString() ?? '',
      site: map['site'] as String?,
      transfert: map['transfert'] as bool? ?? false,
      libelle: map['libelle'] as String?,
    );
  }

  factory StockMouvementModel.fromEntity(StockMouvementEntity entity) {
    return StockMouvementModel(
      id: entity.id,
      produitId: entity.produitId,
      type: entity.type,
      quantite: entity.quantite,
      prixUnitaire: entity.prixUnitaire,
      numeroLotFournisseur: entity.numeroLotFournisseur,
      dateExpiration: entity.dateExpiration,
      lotDestinataireId: entity.lotDestinataireId,
      motif: entity.motif,
      dateMouvement: entity.dateMouvement,
      auteurId: entity.auteurId,
      site: entity.site,
      transfert: entity.transfert,
      libelle: entity.libelle,
    );
  }
}
