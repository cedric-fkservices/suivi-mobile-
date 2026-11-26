import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/calibrage_repartition.dart';
import '../../domain/entities/filiere_entity.dart';
import '../../domain/entities/lot_entity.dart';
import '../../domain/repositories/lot_repository.dart';
import '../datasources/lot_remote_data_source.dart';

class LotRepositoryImpl implements LotRepository {
  final LotRemoteDataSource remoteDataSource;

  const LotRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Result<LotEntity>> createLot({
    required String code,
    required String filiere,
    required String espece,
    required String emplacementId,
    required int effectifInitial,
    required DateTime dateDebut,
    required double poidsMoyenInitial,
    required String fournisseur,
    required double coutAchatFcfa,
  }) async {
    try {
      final lotModel = await remoteDataSource.createLot(
        code: code,
        filiere: filiere,
        espece: espece,
        emplacementId: emplacementId,
        effectifInitial: effectifInitial,
        dateDebut: dateDebut,
        poidsMoyenInitial: poidsMoyenInitial,
        fournisseur: fournisseur,
        coutAchatFcfa: coutAchatFcfa,
      );
      return Success(lotModel);
    } on NotFoundException catch (e) {
      return ResultFailure(NotFoundFailure(e.message));
    } on PermissionException catch (e) {
      return ResultFailure(PermissionFailure(e.message));
    } on ServerException catch (e) {
      return ResultFailure(ServerFailure(e.message));
    } catch (e) {
      return const ResultFailure(
        ServerFailure(
          'Une erreur inattendue est survenue lors de la création du cycle.',
        ),
      );
    }
  }

  @override
  Stream<List<LotEntity>> get getLotsStream => remoteDataSource.getLotsStream;

  @override
  Future<Result<LotEntity>> showLot({required String id}) async {
    try {
      final lotModel = await remoteDataSource.showLot(id: id);
      return Success(lotModel);
    } on NotFoundException catch (e) {
      return ResultFailure(NotFoundFailure(e.message));
    } on PermissionException catch (e) {
      return ResultFailure(PermissionFailure(e.message));
    } on ServerException catch (e) {
      return ResultFailure(ServerFailure(e.message));
    } catch (e) {
      return const ResultFailure(
        ServerFailure(
          'Une erreur inattendue est survenue lors de la lecture du cycle.',
        ),
      );
    }
  }

  @override
  Future<Result<void>> deleteLot({required String id}) async {
    try {
      await remoteDataSource.deleteLot(id: id);
      return const Success(null);
    } on NotFoundException catch (e) {
      return ResultFailure(NotFoundFailure(e.message));
    } on PermissionException catch (e) {
      return ResultFailure(PermissionFailure(e.message));
    } on ServerException catch (e) {
      return ResultFailure(ServerFailure(e.message));
    } catch (e) {
      return const ResultFailure(
        ServerFailure(
          'Une erreur inattendue est survenue lors de la suppression du cycle.',
        ),
      );
    }
  }

  @override
  Future<Result<void>> closeLot({
    required String id,
    required int effectifFinal,
    String? affectationId,
  }) async {
    try {
      await remoteDataSource.closeLot(
        id: id,
        effectifFinal: effectifFinal,
        affectationId: affectationId,
      );
      return const Success(null);
    } on NotFoundException catch (e) {
      return ResultFailure(NotFoundFailure(e.message));
    } on PermissionException catch (e) {
      return ResultFailure(PermissionFailure(e.message));
    } on ServerException catch (e) {
      return ResultFailure(ServerFailure(e.message));
    } catch (e) {
      return const ResultFailure(
        ServerFailure(
          'Une erreur inattendue est survenue lors de la clôture du cycle.',
        ),
      );
    }
  }

  @override
  Future<Result<void>> ajusterEffectif({
    required String id,
    required int effectif,
    String? motif,
  }) async {
    try {
      await remoteDataSource.ajusterEffectif(
        id: id,
        effectif: effectif,
        motif: motif,
      );
      return const Success(null);
    } on NotFoundException catch (e) {
      return ResultFailure(NotFoundFailure(e.message));
    } on PermissionException catch (e) {
      return ResultFailure(PermissionFailure(e.message));
    } on ServerException catch (e) {
      return ResultFailure(ServerFailure(e.message));
    } catch (e) {
      return const ResultFailure(
        ServerFailure(
          "Une erreur inattendue est survenue lors de la mise à jour de l'effectif.",
        ),
      );
    }
  }

  @override
  Future<Result<void>> calibrerLot({
    required String lotOrigineId,
    required List<CalibrageRepartition> repartitions,
    int? effectifResteCompte,
    String? affectationId,
  }) async {
    try {
      await remoteDataSource.calibrerLot(
        lotOrigineId: lotOrigineId,
        repartitions: repartitions,
        effectifResteCompte: effectifResteCompte,
        affectationId: affectationId,
      );
      return const Success(null);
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
          'Une erreur inattendue est survenue lors de la répartition du cycle.',
        ),
      );
    }
  }

  @override
  Future<Result<void>> affecter({
    required String lotId,
    required String emplacementId,
    required int effectif,
  }) async {
    try {
      await remoteDataSource.affecter(
        lotId: lotId,
        emplacementId: emplacementId,
        effectif: effectif,
      );
      return const Success(null);
    } on ValidationException catch (e) {
      return ResultFailure(ValidationFailure(e.message));
    } on NotFoundException catch (e) {
      return ResultFailure(NotFoundFailure(e.message));
    } on PermissionException catch (e) {
      return ResultFailure(PermissionFailure(e.message));
    } on ServerException catch (e) {
      return ResultFailure(ServerFailure(e.message));
    } catch (e) {
      return const ResultFailure(
        ServerFailure("Une erreur inattendue est survenue lors de l'affectation."),
      );
    }
  }

  @override
  Future<Result<List<FiliereEntity>>> getFilieres() async {
    try {
      return Success(await remoteDataSource.getFilieres());
    } on PermissionException catch (e) {
      return ResultFailure(PermissionFailure(e.message));
    } on ServerException catch (e) {
      return ResultFailure(ServerFailure(e.message));
    } catch (e) {
      return const ResultFailure(
        ServerFailure('Impossible de charger les filières.'),
      );
    }
  }
}
