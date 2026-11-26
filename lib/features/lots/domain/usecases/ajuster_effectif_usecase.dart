import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../repositories/lot_repository.dart';

class AjusterEffectifParams {
  final String id;
  final int effectif;
  final String? motif;

  const AjusterEffectifParams({
    required this.id,
    required this.effectif,
    this.motif,
  });
}

class AjusterEffectifUseCase implements UseCase<void, AjusterEffectifParams> {
  final LotRepository repository;

  const AjusterEffectifUseCase({required this.repository});

  @override
  Future<Result<void>> call(AjusterEffectifParams params) {
    return repository.ajusterEffectif(
      id: params.id,
      effectif: params.effectif,
      motif: params.motif,
    );
  }
}
