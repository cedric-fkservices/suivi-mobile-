import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../repositories/lot_repository.dart';

class CloseLotParams {
  final String id;
  final int effectifFinal;

  const CloseLotParams({required this.id, required this.effectifFinal});
}

class CloseLotUseCase implements UseCase<void, CloseLotParams> {
  final LotRepository repository;

  const CloseLotUseCase({required this.repository});

  @override
  Future<Result<void>> call(CloseLotParams params) {
    return repository.closeLot(
      id: params.id,
      effectifFinal: params.effectifFinal,
    );
  }
}
