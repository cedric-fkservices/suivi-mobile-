import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/user_entity.dart';
import '../repositories/auth_repository.dart';

class LoginParams {
  final String telephone;
  final String password;

  const LoginParams({required this.telephone, required this.password});
}

class LoginUseCase implements UseCase<UserEntity, LoginParams> {
  final AuthRepository repository;
  const LoginUseCase({required this.repository});

  @override
  Future<Result<UserEntity>> call(LoginParams params) {
    return repository.login(
      telephone: params.telephone,
      password: params.password,
    );
  }
}
