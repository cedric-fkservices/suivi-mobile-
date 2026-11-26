import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/stock_mouvement_entity.dart';
import '../repositories/stock_repository.dart';

class CreateStockMouvementParams {
  final String produitId;
  final TypeMouvement type;
  final double quantite;
  final double? prixUnitaire;
  final String? numeroLotFournisseur;
  final DateTime? dateExpiration;
  final String? lotDestinataireId;
  final String? motif;
  final String? siteId;
  final DateTime? dateMouvement;

  const CreateStockMouvementParams({
    required this.produitId,
    required this.type,
    required this.quantite,
    this.prixUnitaire,
    this.numeroLotFournisseur,
    this.dateExpiration,
    this.lotDestinataireId,
    this.motif,
    this.siteId,
    this.dateMouvement,
  });
}

class CreateStockMouvementUsecase
    implements UseCase<StockMouvementEntity, CreateStockMouvementParams> {
  final StockRepository repository;

  const CreateStockMouvementUsecase({required this.repository});

  @override
  Future<Result<StockMouvementEntity>> call(CreateStockMouvementParams params) {
    return repository.createMouvement(
      produitId: params.produitId,
      type: params.type,
      quantite: params.quantite,
      prixUnitaire: params.prixUnitaire,
      numeroLotFournisseur: params.numeroLotFournisseur,
      dateExpiration: params.dateExpiration,
      lotDestinataireId: params.lotDestinataireId,
      motif: params.motif,
      siteId: params.siteId,
      dateMouvement: params.dateMouvement,
    );
  }
}
