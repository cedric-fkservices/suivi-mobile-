import '../../domain/entities/user_entity.dart';

class UserModel extends UserEntity {
  const UserModel({
    required super.uid,
    required super.nom,
    required super.telephone,
    required super.role,
    required super.actif,
    super.email,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      uid: json['uid']?.toString() ?? '',
      nom: json['nom'] as String? ?? '',
      telephone: json['telephone'] as String? ?? '',
      role: UserRole.fromString(json['role'] as String? ?? 'agent'),
      actif: json['actif'] as bool? ?? true,
      email: json['email'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'nom': nom,
      'telephone': telephone,
      'role': role.name,
      'actif': actif,
      'email': email,
    };
  }

  factory UserModel.fromEntity(UserEntity entity) {
    return UserModel(
      uid: entity.uid,
      nom: entity.nom,
      telephone: entity.telephone,
      role: entity.role,
      actif: entity.actif,
      email: entity.email,
    );
  }
}
