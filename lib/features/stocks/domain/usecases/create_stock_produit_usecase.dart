import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/stock_produit_entity.dart';
import '../repositories/stock_repository.dart';

class CreateStockProduitParams {
  final String nom;
  final CategorieProduit categorie;
  final double quantiteActuelle;
  final String unite;
  final double seuilAlerte;
  final String fournisseur;
  final double prixMoyenUnitaire;
  final DateTime? dateExpirationProche;
  final double? poidsUnitaireKg;

  const CreateStockProduitParams({
    required this.nom,
    required this.categorie,
    required this.quantiteActuelle,
    required this.unite,
    required this.seuilAlerte,
    required this.fournisseur,
    required this.prixMoyenUnitaire,
    this.dateExpirationProche,
    this.poidsUnitaireKg,
  });
}

class CreateStockProduitUsecase
    implements UseCase<StockProduitEntity, CreateStockProduitParams> {
  final StockRepository repository;

  const CreateStockProduitUsecase({required this.repository});

  @override
  Future<Result<StockProduitEntity>> call(CreateStockProduitParams params) {
    return repository.createProduit(
      nom: params.nom,
      categorie: params.categorie,
      quantiteActuelle: params.quantiteActuelle,
      unite: params.unite,
      seuilAlerte: params.seuilAlerte,
      fournisseur: params.fournisseur,
      prixMoyenUnitaire: params.prixMoyenUnitaire,
      dateExpirationProche: params.dateExpirationProche,
      poidsUnitaireKg: params.poidsUnitaireKg,
    );
  }
}
