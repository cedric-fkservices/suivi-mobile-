import 'package:equatable/equatable.dart';

class FiliereEntity extends Equatable {
  final String id;
  final String nom;
  final List<String> especes;

  const FiliereEntity({
    required this.id,
    required this.nom,
    required this.especes,
  });

  @override
  List<Object?> get props => [id, nom, especes];
}
