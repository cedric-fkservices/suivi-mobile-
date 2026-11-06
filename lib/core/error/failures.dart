sealed class Failure {
  final String message;
  const Failure(this.message);

  @override
  String toString() => message;
}

class ServerFailure extends Failure {
  const ServerFailure([super.message = 'Une erreur est survenue. Réessayez.']);
}

class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'Vérifiez votre connexion internet.']);
}

class AuthFailure extends Failure {
  const AuthFailure(super.message);
}

class PermissionFailure extends Failure {
  const PermissionFailure([super.message = 'Accès non autorisé.']);
}

class NotFoundFailure extends Failure {
  const NotFoundFailure([super.message = 'Élément introuvable.']);
}

class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}
