import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../repositories/activity_repository.dart';

class DeleteActivityUseCase implements UseCase<void, String> {
  final ActivityRepository repository;

  const DeleteActivityUseCase({required this.repository});

  @override
  Future<Result<void>> call(String activityId) {
    return repository.deleteActivity(id: activityId);
  }
}
