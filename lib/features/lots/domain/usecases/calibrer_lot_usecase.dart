import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/calibrage_repartition.dart';
import '../repositories/lot_repository.dart';

class CalibrerLotParams {
  final String lotOrigineId;
  final List<CalibrageRepartition> repartitions;
  final int? effectifResteCompte;
  final String? affectationId;

  const CalibrerLotParams({
    required this.lotOrigineId,
    required this.repartitions,
    this.effectifResteCompte,
    this.affectationId,
  });
}

class CalibrerLotUsecase implements UseCase<void, CalibrerLotParams> {
  final LotRepository repository;

  const CalibrerLotUsecase({required this.repository});

  @override
  Future<Result<void>> call(CalibrerLotParams params) {
    return repository.calibrerLot(
      lotOrigineId: params.lotOrigineId,
      repartitions: params.repartitions,
      effectifResteCompte: params.effectifResteCompte,
      affectationId: params.affectationId,
    );
  }
}
