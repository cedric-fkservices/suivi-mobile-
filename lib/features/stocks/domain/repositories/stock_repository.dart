import '../../../../core/utils/result.dart';
import '../entities/stock_mouvement_entity.dart';
import '../entities/stock_produit_entity.dart';

abstract class StockRepository {
  Future<Result<StockProduitEntity>> createProduit({
    required String nom,
    required CategorieProduit categorie,
    required double quantiteActuelle,
    required String unite,
    required double seuilAlerte,
    required String fournisseur,
    required double prixMoyenUnitaire,
    DateTime? dateExpirationProche,
    double? poidsUnitaireKg,
  });

  Stream<List<StockProduitEntity>> get getProduitsStream;

  Future<Result<StockProduitEntity>> showProduit({required String id});

  Future<Result<StockMouvementEntity>> createMouvement({
    required String produitId,
    required TypeMouvement type,
    required double quantite,
    double? prixUnitaire,
    String? numeroLotFournisseur,
    DateTime? dateExpiration,
    String? lotDestinataireId,
    String? motif,
    String? siteId,
    DateTime? dateMouvement,
  });

  Stream<List<StockMouvementEntity>> getMouvementsStream({
    required String produitId,
  });
}
