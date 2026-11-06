import 'package:aqua_gestion/core/utils/result.dart';
import 'package:aqua_gestion/features/lots/domain/entities/calibrage_repartition.dart';
import 'package:aqua_gestion/features/lots/domain/entities/filiere_entity.dart';
import 'package:aqua_gestion/features/lots/domain/entities/lot_entity.dart';

abstract class LotRepository {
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
  });

  Stream<List<LotEntity>> get getLotsStream;

  Future<Result<LotEntity>> showLot({required String id});

  Future<Result<void>> deleteLot({required String id});

  Future<Result<void>> closeLot({
    required String id,
    required int effectifFinal,
  });

  Future<Result<void>> calibrerLot({
    required String lotOrigineId,
    required List<CalibrageRepartition> repartitions,
  });

  Future<Result<List<FiliereEntity>>> getFilieres();
}
