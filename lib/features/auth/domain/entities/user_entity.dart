import 'package:equatable/equatable.dart';

enum UserRole {
  superadmin,
  patron,
  agent;

  static UserRole fromString(String value) {
    return UserRole.values.firstWhere(
      (r) => r.name == value,
      orElse: () => UserRole.agent,
    );
  }
}

class UserEntity extends Equatable {
  final String uid;
  final String nom;
  final String telephone;
  final UserRole role;
  final bool actif;

  final String? email;

  const UserEntity({
    required this.uid,
    required this.nom,
    required this.telephone,
    required this.role,
    required this.actif,
    this.email,
  });

  bool get isPatron => role == UserRole.patron;
  bool get isAgent => role == UserRole.agent;
  bool get isSuperAdmin => role == UserRole.superadmin;

  @override
  List<Object?> get props => [uid, nom, telephone, role, actif, email];
}
