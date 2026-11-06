import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../repositories/lot_repository.dart';

class DeleteLotUseCase implements UseCase<void, String> {
  final LotRepository repository;

  const DeleteLotUseCase({required this.repository});

  @override
  Future<Result<void>> call(String id) => repository.deleteLot(id: id);
}
