class AuthException implements Exception {
  final String message;
  const AuthException(this.message);
}

class ServerException implements Exception {
  final String message;
  const ServerException([this.message = 'Erreur serveur.']);

  @override
  String toString() => message;
}

class NetworkException extends ServerException {
  const NetworkException([
    super.message = 'Serveur injoignable. Vérifiez votre connexion internet.',
  ]);
}

class NotFoundException extends ServerException {
  const NotFoundException([super.message = 'Élément introuvable.']);
}

class PermissionException extends ServerException {
  const PermissionException([super.message = 'Accès non autorisé.']);
}

class ValidationException extends ServerException {
  const ValidationException(super.message);
}
