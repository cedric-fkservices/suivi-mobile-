import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/user_entity.dart';
import '../repositories/auth_repository.dart';

class CreateAgentParams {
  final String nom;
  final String telephone;
  final String password;
  final String? email;

  const CreateAgentParams({
    required this.nom,
    required this.telephone,
    required this.password,
    this.email,
  });
}

class CreateAgentAccountUseCase
    implements UseCase<UserEntity, CreateAgentParams> {
  final AuthRepository repository;
  const CreateAgentAccountUseCase({required this.repository});

  @override
  Future<Result<UserEntity>> call(CreateAgentParams params) {
    return repository.createAgentAccount(
      nom: params.nom,
      telephone: params.telephone,
      password: params.password,
      email: params.email,
    );
  }
}
