import '../../../../core/network/api_client.dart';
import '../../../../core/network/polling_stream.dart';
import '../../domain/entities/stock_mouvement_entity.dart';
import '../../domain/entities/stock_produit_entity.dart';
import '../models/stock_mouvement_model.dart';
import '../models/stock_produit_model.dart';

abstract class StockRemoteDataSource {
  Future<StockProduitModel> createProduit({
    required String nom,
    required CategorieProduit categorie,
    required double quantiteActuelle,
    required String unite,
    required double seuilAlerte,
    required String fournisseur,
    required double prixMoyenUnitaire,
    DateTime? dateExpirationProche,
  });

  Stream<List<StockProduitModel>> get getProduitsStream;

  Future<StockProduitModel> showProduit({required String id});

  Future<StockMouvementModel> createMouvement({
    required String produitId,
    required TypeMouvement type,
    required double quantite,
    double? prixUnitaire,
    String? numeroLotFournisseur,
    DateTime? dateExpiration,
    String? lotDestinataireId,
    String? motif,
  });

  Stream<List<StockMouvementModel>> getMouvementsStream({
    required String produitId,
  });
}

class StockRemoteDataSourceImpl implements StockRemoteDataSource {
  StockRemoteDataSourceImpl({required this.client});

  final ApiClient client;

  String _jour(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Future<StockProduitModel> createProduit({
    required String nom,
    required CategorieProduit categorie,
    required double quantiteActuelle,
    required String unite,
    required double seuilAlerte,
    required String fournisseur,
    required double prixMoyenUnitaire,
    DateTime? dateExpirationProche,
  }) async {
    final json = await client.post(
      '/stocks-produits',
      body: {
        'nom': nom,
        'categorie': categorie.name,
        'unite': unite,
        'seuil_alerte': seuilAlerte,
        if (fournisseur.isNotEmpty) 'fournisseur': fournisseur,
        'prix_moyen_unitaire': prixMoyenUnitaire,
        if (quantiteActuelle > 0) 'quantite_initiale': quantiteActuelle,
        if (quantiteActuelle > 0 && dateExpirationProche != null)
          'date_expiration': _jour(dateExpirationProche),
      },
    );
    final produit = StockProduitModel.fromJson(
      unwrap<Map<String, dynamic>>(json),
    );

    client.notifyChanged(ApiResources.stocks);
    return produit;
  }

  @override
  Stream<List<StockProduitModel>> get getProduitsStream {
    return pollingStream(
      client: client,
      resources: {ApiResources.stocks},
      fetch: () async {
        final json = await client.get('/stocks-produits');
        return unwrap<List<dynamic>>(json)
            .map((p) => StockProduitModel.fromJson(p as Map<String, dynamic>))
            .toList();
      },
    );
  }

  @override
  Future<StockProduitModel> showProduit({required String id}) async =>
      StockProduitModel.fromJson(
        unwrap<Map<String, dynamic>>(await client.get('/stocks-produits/$id')),
      );

  @override
  Future<StockMouvementModel> createMouvement({
    required String produitId,
    required TypeMouvement type,
    required double quantite,
    double? prixUnitaire,
    String? numeroLotFournisseur,
    DateTime? dateExpiration,
    String? lotDestinataireId,
    String? motif,
  }) async {
    final json = await client.post(
      '/stocks-produits/$produitId/mouvements',
      body: {
        'type': type.name,
        'quantite': quantite,
        'prix_unitaire': ?prixUnitaire,
        if (numeroLotFournisseur != null && numeroLotFournisseur.isNotEmpty)
          'numero_lot_fournisseur': numeroLotFournisseur,
        if (dateExpiration != null) 'date_expiration': _jour(dateExpiration),
        'lot_destinataire_id': ?lotDestinataireId,
        if (motif != null && motif.isNotEmpty) 'motif': motif,
      },
    );
    client.notifyChanged(ApiResources.stocks);
    return StockMouvementModel.fromJson(unwrap<Map<String, dynamic>>(json));
  }

  @override
  Stream<List<StockMouvementModel>> getMouvementsStream({
    required String produitId,
  }) {
    return pollingStream(
      client: client,
      resources: {ApiResources.stocks},
      fetch: () async {
        final json = await client.get('/stocks-produits/$produitId/mouvements');
        return unwrap<List<dynamic>>(json)
            .map((m) => StockMouvementModel.fromJson(m as Map<String, dynamic>))
            .toList();
      },
    );
  }
}
