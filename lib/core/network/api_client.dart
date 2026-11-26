import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../error/exceptions.dart';

class ApiResources {
  ApiResources._();

  static const activities = 'activities';
  static const templates = 'activity-templates';
  static const lots = 'lots';
  static const locations = 'locations';
  static const stocks = 'stocks';
  static const users = 'users';
}

class ApiClient {
  ApiClient({
    String baseUrl = ApiConfig.baseUrl,
    http.Client? httpClient,
    FlutterSecureStorage? storage,
  }) : _baseUrl = baseUrl.endsWith('/')
           ? baseUrl.substring(0, baseUrl.length - 1)
           : baseUrl,
       _http = httpClient ?? http.Client(),
       _storage = storage ?? const FlutterSecureStorage();

  static const _tokenKey = 'api_token';
  static const _userKey = 'api_user';
  static const _siteKey = 'api_site';

  final String _baseUrl;
  final http.Client _http;
  final FlutterSecureStorage _storage;

  String? _token;
  bool _tokenLoaded = false;
  String? _siteId;
  bool _siteLoaded = false;

  final _changes = StreamController<String>.broadcast();
  final _unauthorized = StreamController<void>.broadcast();

  Stream<String> get changes => _changes.stream;

  Stream<void> get unauthorized => _unauthorized.stream;

  void notifyChanged(String resource) => _changes.add(resource);

  Future<String?> get token async {
    if (!_tokenLoaded) {
      _token = await _storage.read(key: _tokenKey);
      _tokenLoaded = true;
    }
    return _token;
  }

  Future<String?> get siteId async {
    if (!_siteLoaded) {
      _siteId = await _storage.read(key: _siteKey);
      _siteLoaded = true;
    }
    return _siteId;
  }

  Future<void> setSite(String? id) async {
    _siteId = id;
    _siteLoaded = true;
    if (id == null) {
      await _storage.delete(key: _siteKey);
    } else {
      await _storage.write(key: _siteKey, value: id);
    }
  }

  Future<void> saveSession({
    required String token,
    required Map<String, dynamic> user,
  }) async {
    _token = token;
    _tokenLoaded = true;
    await _storage.write(key: _tokenKey, value: token);
    await saveUser(user);
  }

  Future<void> saveUser(Map<String, dynamic> user) =>
      _storage.write(key: _userKey, value: jsonEncode(user));

  Future<Map<String, dynamic>?> cachedUser() async {
    final raw = await _storage.read(key: _userKey);
    return raw == null ? null : jsonDecode(raw) as Map<String, dynamic>;
  }

  Future<void> clearSession() async {
    _token = null;
    _tokenLoaded = true;
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _userKey);
    await setSite(null);
  }

  Future<dynamic> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);

  Future<dynamic> post(String path, {Object? body}) =>
      _send('POST', path, body: body);

  Future<dynamic> put(String path, {Object? body}) =>
      _send('PUT', path, body: body);

  Future<dynamic> patch(String path, {Object? body}) =>
      _send('PATCH', path, body: body);

  Future<dynamic> delete(String path, {Object? body}) =>
      _send('DELETE', path, body: body);

  Future<dynamic> postMultipart(
    String path, {
    Map<String, String> fields = const {},
    String? fileField,
    List<int>? fileBytes,
    String filename = 'photo.jpg',
  }) async {
    final request = http.MultipartRequest('POST', _uri(path))
      ..headers.addAll(await _headers(json: false))
      ..fields.addAll(fields);
    if (fileField != null && fileBytes != null) {
      request.files.add(
        http.MultipartFile.fromBytes(fileField, fileBytes, filename: filename),
      );
    }
    return _guard(
      () async => http.Response.fromStream(
        await _http.send(request).timeout(ApiConfig.timeout),
      ),
    );
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    final uri = Uri.parse('$_baseUrl${path.startsWith('/') ? path : '/$path'}');
    return query == null || query.isEmpty
        ? uri
        : uri.replace(queryParameters: query);
  }

  Future<Map<String, String>> _headers({bool json = true}) async {
    final jeton = await token;
    final site = await siteId;
    return {
      'Accept': 'application/json',
      if (json) 'Content-Type': 'application/json',
      if (jeton != null) 'Authorization': 'Bearer $jeton',
      'X-Site-Id': ?site,
    };
  }

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
  }) async {
    final request = http.Request(method, _uri(path, query))
      ..headers.addAll(await _headers());
    if (body != null) request.body = jsonEncode(body);
    return _guard(
      () async => http.Response.fromStream(
        await _http.send(request).timeout(ApiConfig.timeout),
      ),
    );
  }

  Future<dynamic> _guard(Future<http.Response> Function() call) async {
    final http.Response response;
    try {
      response = await call();
    } on SocketException {
      throw const NetworkException();
    } on TimeoutException {
      throw const NetworkException(
        'Le serveur met trop de temps à répondre. Réessayez.',
      );
    } on http.ClientException {
      throw const NetworkException();
    } on HttpException {
      throw const NetworkException(
        "Le serveur a refusé la connexion (protection de l'hébergeur). Réessayez ou contactez l'administrateur.",
      );
    } on HandshakeException {
      throw const NetworkException(
        'Connexion sécurisée impossible avec le serveur.',
      );
    }
    return _handle(response);
  }

  dynamic _handle(http.Response response) {
    final status = response.statusCode;
    dynamic data;
    if (response.bodyBytes.isNotEmpty) {
      String texte;
      try {
        texte = utf8.decode(response.bodyBytes);
      } on FormatException {
        texte = response.body;
      }
      try {
        data = jsonDecode(texte);
      } on FormatException {
        data = null;
      }
    }

    if (status >= 200 && status < 300) return data;

    final message = _protectionHebergeur(data) ?? _message(data);

    switch (status) {
      case 401:
        unawaited(clearSession());
        _unauthorized.add(null);
        throw const AuthException('Session expirée : reconnectez-vous.');
      case 403:
        throw PermissionException(message ?? 'Accès non autorisé.');
      case 404:
        throw NotFoundException(message ?? 'Élément introuvable.');
      case 422:
        throw ValidationException(message ?? 'Données invalides.');
      case 429:
        throw const ServerException(
          'Trop de tentatives. Patientez une minute puis réessayez.',
        );
      default:
        throw ServerException(
          message ?? 'Erreur serveur ($status). Réessayez.',
        );
    }
  }

  String? _protectionHebergeur(dynamic data) {
    final message = data is Map<String, dynamic> ? data['message'] : null;
    if (message is String && message.toLowerCase().contains('imunify360')) {
      return "Le serveur refuse l'application (protection anti-robot de l'hébergeur). Demandez à l'administrateur d'autoriser /api.";
    }
    return null;
  }

  String? _message(dynamic data) {
    if (data is! Map<String, dynamic>) return null;
    final errors = data['errors'];
    if (errors is Map && errors.isNotEmpty) {
      final premier = errors.values.first;
      if (premier is List && premier.isNotEmpty) {
        return premier.first.toString();
      }
    }
    final message = data['message'];
    return message is String && message.isNotEmpty ? message : null;
  }
}

T unwrap<T>(dynamic json) =>
    (json is Map<String, dynamic> && json.containsKey('data')
            ? json['data']
            : json)
        as T;
