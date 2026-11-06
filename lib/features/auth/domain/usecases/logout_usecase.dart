import 'package:aqua_gestion/core/usecase/usecase.dart';
import 'package:aqua_gestion/core/utils/result.dart';
import 'package:aqua_gestion/features/auth/domain/repositories/auth_repository.dart';

class LogoutUsecase implements UseCase<void, NoParams> {
  final AuthRepository repository;

  const LogoutUsecase({required this.repository});

  @override
  Future<Result<void>> call(NoParams params) {
    return repository.logout();
  }
}
