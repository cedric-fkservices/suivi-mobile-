import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;

  const AuthRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Result<UserEntity>> login({
    required String telephone,
    required String password,
  }) async {
    try {
      final userModel = await remoteDataSource.login(
        telephone: telephone,
        password: password,
      );
      return Success(userModel);
    } on AuthException catch (e) {
      return ResultFailure(AuthFailure(e.message));
    } catch (e) {
      return const ResultFailure(
        AuthFailure('Une erreur inattendue est survenue lors de la connexion.'),
      );
    }
  }

  @override
  Stream<UserEntity?> get authStateChanges => remoteDataSource.authStateChanges;

  @override
  Future<Result<UserEntity>> createAgentAccount({
    required String nom,
    required String telephone,
    required String password,
    String? email,
  }) async {
    try {
      final agentModel = await remoteDataSource.createAgentAccount(
        nom: nom,
        telephone: telephone,
        password: password,
        email: email,
      );
      return Success(agentModel);
    } on AuthException catch (e) {
      return ResultFailure(AuthFailure(e.message));
    } catch (e) {
      return const ResultFailure(
        AuthFailure('Erreur inattendue lors de la création du compte agent.'),
      );
    }
  }

  @override
  Future<Result<UserEntity>> updateUser({
    required String uid,
    String? nom,
    String? telephone,
    String? email,
    bool clearEmail = false,
    String? password,
    bool? actif,
  }) async {
    try {
      final user = await remoteDataSource.updateUser(
        uid: uid,
        nom: nom,
        telephone: telephone,
        email: email,
        clearEmail: clearEmail,
        password: password,
        actif: actif,
      );
      return Success(user);
    } on AuthException catch (e) {
      return ResultFailure(AuthFailure(e.message));
    } catch (e) {
      return const ResultFailure(
        AuthFailure('Erreur inattendue lors de la modification du compte.'),
      );
    }
  }

  @override
  Future<Result<void>> logout() async {
    try {
      await remoteDataSource.logout();
      return Success(null);
    } on AuthException catch (e) {
      return ResultFailure(AuthFailure(e.message));
    } catch (e) {
      return const ResultFailure(
        AuthFailure(
          'Une erreur inattendue est survenue lors de la deconnexion ',
        ),
      );
    }
  }

  @override
  Future<Result<UserEntity?>> getCurrentUser() {
    throw UnimplementedError('Géré dans la tranche suivante.');
  }

  @override
  Stream<List<UserEntity>> get getUsersStream =>
      remoteDataSource.getUsersStream;
}
