import 'dart:async';

import 'package:aqua_gestion/features/auth/data/models/user_model.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/polling_stream.dart';

abstract class AuthRemoteDataSource {
  Future<UserModel> login({
    required String telephone,
    required String password,
  });

  Stream<UserModel?> get authStateChanges;

  Stream<List<UserModel>> get getUsersStream;

  Future<void> logout();

  Future<UserModel> createAgentAccount({
    required String nom,
    required String telephone,
    required String password,
    String? email,
  });

  Future<UserModel> updateUser({
    required String uid,
    String? nom,
    String? telephone,
    String? email,
    bool clearEmail = false,
    String? password,
    bool? actif,
  });
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  AuthRemoteDataSourceImpl({required this.client}) {
    client.unauthorized.listen((_) => _session.add(null));
  }

  final ApiClient client;
  ApiClient get _client => client;
  final _session = StreamController<UserModel?>.broadcast();

  @override
  Future<UserModel> login({
    required String telephone,
    required String password,
  }) async {
    try {
      final json = await _client.post(
        '/login',
        body: {
          'telephone': telephone.replaceAll(RegExp(r'\s+'), ''),
          'password': password,
        },
      ) as Map<String, dynamic>;

      final userJson = json['user'] as Map<String, dynamic>;
      await _client.saveSession(token: json['token'] as String, user: userJson);

      final user = UserModel.fromJson(userJson);
      _session.add(user);
      return user;
    } on ValidationException catch (e) {
      throw AuthException(e.message);
    } on ServerException catch (e) {
      throw AuthException(e.message);
    }
  }

  @override
  Future<void> logout() async {
    try {
      await _client.post('/logout');
    } catch (_) {}
    await _client.clearSession();
    _session.add(null);
  }

  @override
  Future<UserModel> createAgentAccount({
    required String nom,
    required String telephone,
    required String password,
    String? email,
  }) async {
    try {
      final json = await _client.post(
        '/users',
        body: {
          'nom': nom,
          'telephone': telephone.replaceAll(RegExp(r'\s+'), ''),
          'password': password,
          if (email != null && email.isNotEmpty) 'email': email,
        },
      );
      _client.notifyChanged(ApiResources.users);
      return UserModel.fromJson(unwrap<Map<String, dynamic>>(json));
    } on ServerException catch (e) {
      throw AuthException(e.message);
    }
  }

  @override
  Future<UserModel> updateUser({
    required String uid,
    String? nom,
    String? telephone,
    String? email,
    bool clearEmail = false,
    String? password,
    bool? actif,
  }) async {
    try {
      final json = await _client.patch(
        '/users/$uid',
        body: {
          'nom': ?nom,
          if (telephone != null)
            'telephone': telephone.replaceAll(RegExp(r'\s+'), ''),
          if (clearEmail) 'email': null else 'email': ?email,
          if (password != null && password.isNotEmpty) 'password': password,
          'actif': ?actif,
        },
      );
      _client.notifyChanged(ApiResources.users);
      return UserModel.fromJson(unwrap<Map<String, dynamic>>(json));
    } on ServerException catch (e) {
      throw AuthException(e.message);
    }
  }

  Future<UserModel?> _restaurer() async {
    if (await _client.token == null) return null;
    try {
      final json = await _client
          .get('/me')
          .timeout(const Duration(seconds: 6));
      final userJson = unwrap<Map<String, dynamic>>(json);
      await _client.saveUser(userJson);
      final user = UserModel.fromJson(userJson);
      return user.actif ? user : null;
    } on NetworkException {
      final cache = await _client.cachedUser();
      return cache == null ? null : UserModel.fromJson(cache);
    } on TimeoutException {
      final cache = await _client.cachedUser();
      return cache == null ? null : UserModel.fromJson(cache);
    } catch (_) {
      return null;
    }
  }

  @override
  Stream<UserModel?> get authStateChanges async* {
    yield await _restaurer();
    yield* _session.stream;
  }

  @override
  Stream<List<UserModel>> get getUsersStream {
    return pollingStream(
      client: _client,
      resources: {ApiResources.users},
      fetch: () async {
        final json = await _client.get('/users');
        return unwrap<List<dynamic>>(json)
            .map((u) => UserModel.fromJson(u as Map<String, dynamic>))
            .toList();
      },
    );
  }
}
