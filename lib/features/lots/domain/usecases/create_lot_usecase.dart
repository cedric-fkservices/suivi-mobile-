import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/lot_entity.dart';
import '../repositories/lot_repository.dart';

class CreateLotParams {
  final String code;
  final String filiere;
  final String espece;
  final String emplacementId;
  final int effectifInitial;
  final DateTime dateDebut;
  final double poidsMoyenInitial;
  final String fournisseur;
  final double coutAchatFcfa;

  const CreateLotParams({
    required this.code,
    required this.filiere,
    required this.espece,
    required this.emplacementId,
    required this.effectifInitial,
    required this.dateDebut,
    required this.poidsMoyenInitial,
    required this.fournisseur,
    required this.coutAchatFcfa,
  });
}

class CreateLotUseCase implements UseCase<LotEntity, CreateLotParams> {
  final LotRepository repository;

  const CreateLotUseCase({required this.repository});

  @override
  Future<Result<LotEntity>> call(CreateLotParams params) {
    return repository.createLot(
      code: params.code,
      filiere: params.filiere,
      espece: params.espece,
      emplacementId: params.emplacementId,
      effectifInitial: params.effectifInitial,
      dateDebut: params.dateDebut,
      poidsMoyenInitial: params.poidsMoyenInitial,
      fournisseur: params.fournisseur,
      coutAchatFcfa: params.coutAchatFcfa,
    );
  }
}
