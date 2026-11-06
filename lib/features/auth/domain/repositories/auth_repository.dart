import '../../../../core/utils/result.dart';
import '../entities/user_entity.dart';

abstract class AuthRepository {
  Future<Result<UserEntity>> login({
    required String telephone,
    required String password,
  });

  Future<Result<UserEntity>> createAgentAccount({
    required String nom,
    required String telephone,
    required String password,
    String? email,
  });

  Future<Result<UserEntity>> updateUser({
    required String uid,
    String? nom,
    String? telephone,
    String? email,
    bool clearEmail = false,
    String? password,
    bool? actif,
  });

  Future<Result<void>> logout();

  Stream<UserEntity?> get authStateChanges;

  Future<Result<UserEntity?>> getCurrentUser();

  Stream<List<UserEntity>> get getUsersStream;
}
