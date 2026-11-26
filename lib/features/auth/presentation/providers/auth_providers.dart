import 'package:aqua_gestion/core/providers/api_providers.dart';
import 'package:aqua_gestion/core/providers/push_providers.dart';
import 'package:aqua_gestion/core/usecase/usecase.dart';
import 'package:aqua_gestion/features/auth/domain/usecases/logout_usecase.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/auth_remote_data_source.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/create_agent_account_usecase.dart';
import '../../domain/usecases/login_usecase.dart';

final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  return AuthRemoteDataSourceImpl(client: ref.watch(apiClientProvider));
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    remoteDataSource: ref.watch(authRemoteDataSourceProvider),
  );
});

final loginUseCaseProvider = Provider<LoginUseCase>((ref) {
  return LoginUseCase(repository: ref.watch(authRepositoryProvider));
});

final logoutUseCaseProvider = Provider<LogoutUsecase>((ref) {
  return LogoutUsecase(repository: ref.watch(authRepositoryProvider));
});

final createAgentAccountUseCaseProvider = Provider<CreateAgentAccountUseCase>((
  ref,
) {
  return CreateAgentAccountUseCase(
    repository: ref.watch(authRepositoryProvider),
  );
});

final authStateChangesProvider = StreamProvider<UserEntity?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges;
});

final usersStreamProvider = StreamProvider<List<UserEntity>>((ref) {
  return ref.watch(authRepositoryProvider).getUsersStream;
}, retry: (retryCount, error) => null);

class AuthController extends AsyncNotifier<UserEntity?> {
  @override
  Future<UserEntity?> build() async {
    return null;
  }

  Future<bool> login({
    required String telephone,
    required String password,
  }) async {
    state = const AsyncValue.loading();

    final loginUseCase = ref.read(loginUseCaseProvider);

    final result = await loginUseCase.call(
      LoginParams(telephone: telephone, password: password),
    );

    return result.when(
      success: (user) {
        state = AsyncValue.data(user);
        return true;
      },
      failure: (failure) {
        state = AsyncValue.error(failure.message, StackTrace.current);
        return false;
      },
    );
  }

  Future<void> logout() async {
    state = const AsyncValue.loading();

    await ref.read(pushServiceProvider).unregister();

    final logoutUseCase = ref.read(logoutUseCaseProvider);

    final result = await logoutUseCase.call(const NoParams());

    return result.when(
      success: (_) {
        state = const AsyncValue.data(null);
      },
      failure: (failure) {
        state = AsyncValue.error(failure.message, StackTrace.current);
      },
    );
  }

  Future<bool> createAgentAccount({
    required String nom,
    required String telephone,
    required String password,
    String? email,
  }) async {
    state = const AsyncValue.loading();

    final createAgentUseCase = ref.read(createAgentAccountUseCaseProvider);
    final result = await createAgentUseCase.call(
      CreateAgentParams(
        nom: nom,
        telephone: telephone,
        password: password,
        email: email,
      ),
    );

    return result.when(
      success: (agent) {
        state = const AsyncValue.data(null);
        return true;
      },
      failure: (failure) {
        state = AsyncValue.error(failure.message, StackTrace.current);
        return false;
      },
    );
  }

  Future<bool> updateUser({
    required String uid,
    String? nom,
    String? telephone,
    String? email,
    bool clearEmail = false,
    String? password,
    bool? actif,
  }) async {
    state = const AsyncValue.loading();

    final result = await ref
        .read(authRepositoryProvider)
        .updateUser(
          uid: uid,
          nom: nom,
          telephone: telephone,
          email: email,
          clearEmail: clearEmail,
          password: password,
          actif: actif,
        );

    return result.when(
      success: (_) {
        state = const AsyncValue.data(null);
        return true;
      },
      failure: (failure) {
        state = AsyncValue.error(failure.message, StackTrace.current);
        return false;
      },
    );
  }
}

final authControllerProvider =
    AsyncNotifierProvider<AuthController, UserEntity?>(AuthController.new);
