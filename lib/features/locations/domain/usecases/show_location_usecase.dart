import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/location_entity.dart';
import '../repositories/location_repository.dart';

class ShowLocationUseCase implements UseCase<LocationEntity, String> {
  final LocationRepository repository;

  const ShowLocationUseCase({required this.repository});

  @override
  Future<Result<LocationEntity>> call(String id) {
    return repository.showLocation(id: id);
  }
}
