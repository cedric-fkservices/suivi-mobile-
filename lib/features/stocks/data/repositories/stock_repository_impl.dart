import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/stock_mouvement_entity.dart';
import '../../domain/entities/stock_produit_entity.dart';
import '../../domain/repositories/stock_repository.dart';
import '../datasources/stock_remote_data_source.dart';

class StockRepositoryImpl implements StockRepository {
  final StockRemoteDataSource remoteDataSource;

  const StockRepositoryImpl({required this.remoteDataSource});

  @override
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
  }) async {
    try {
      final produitModel = await remoteDataSource.createProduit(
        nom: nom,
        categorie: categorie,
        quantiteActuelle: quantiteActuelle,
        unite: unite,
        seuilAlerte: seuilAlerte,
        fournisseur: fournisseur,
        prixMoyenUnitaire: prixMoyenUnitaire,
        dateExpirationProche: dateExpirationProche,
        poidsUnitaireKg: poidsUnitaireKg,
      );
      return Success(produitModel);
    } on PermissionException catch (e) {
      return ResultFailure(PermissionFailure(e.message));
    } on ServerException catch (e) {
      return ResultFailure(ServerFailure(e.message));
    } catch (e) {
      return const ResultFailure(
        ServerFailure(
          'Une erreur inattendue est survenue lors de la création du produit.',
        ),
      );
    }
  }

  @override
  Stream<List<StockProduitEntity>> get getProduitsStream =>
      remoteDataSource.getProduitsStream;

  @override
  Future<Result<StockProduitEntity>> showProduit({required String id}) async {
    try {
      final produitModel = await remoteDataSource.showProduit(id: id);
      return Success(produitModel);
    } on NotFoundException catch (e) {
      return ResultFailure(NotFoundFailure(e.message));
    } on PermissionException catch (e) {
      return ResultFailure(PermissionFailure(e.message));
    } on ServerException catch (e) {
      return ResultFailure(ServerFailure(e.message));
    } catch (e) {
      return const ResultFailure(
        ServerFailure(
          'Une erreur inattendue est survenue lors de la lecture du produit.',
        ),
      );
    }
  }

  @override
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
  }) async {
    try {
      final mouvementModel = await remoteDataSource.createMouvement(
        produitId: produitId,
        type: type,
        quantite: quantite,
        prixUnitaire: prixUnitaire,
        numeroLotFournisseur: numeroLotFournisseur,
        dateExpiration: dateExpiration,
        lotDestinataireId: lotDestinataireId,
        motif: motif,
        siteId: siteId,
        dateMouvement: dateMouvement,
      );
      return Success(mouvementModel);
    } on NotFoundException catch (e) {
      return ResultFailure(NotFoundFailure(e.message));
    } on ValidationException catch (e) {
      return ResultFailure(ValidationFailure(e.message));
    } on PermissionException catch (e) {
      return ResultFailure(PermissionFailure(e.message));
    } on ServerException catch (e) {
      return ResultFailure(ServerFailure(e.message));
    } catch (e) {
      return const ResultFailure(
        ServerFailure(
          'Une erreur inattendue est survenue lors de la création du mouvement.',
        ),
      );
    }
  }

  @override
  Stream<List<StockMouvementEntity>> getMouvementsStream({
    required String produitId,
  }) {
    return remoteDataSource.getMouvementsStream(produitId: produitId);
  }
}
