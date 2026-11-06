import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../repositories/location_repository.dart';

class DeleteLocationUseCase implements UseCase<void, String> {
  final LocationRepository repository;

  const DeleteLocationUseCase({required this.repository});

  @override
  Future<Result<void>> call(String id) {
    return repository.deleteLocation(id: id);
  }
}
