import '../../../activities/data/models/activity_model.dart' show parseApiDate;
import '../../domain/entities/lot_entity.dart';

class LotModel extends LotEntity {
  const LotModel({
    required super.id,
    required super.code,
    required super.filiere,
    required super.espece,
    required super.emplacementId,
    required super.emplacementNom,
    required super.effectifInitial,
    required super.effectifActuel,
    super.effectifTransfere,
    required super.dateDebut,
    required super.poidsMoyenInitial,
    required super.fournisseur,
    required super.coutAchatFcfa,
    required super.statut,
    required super.dateCreation,
    super.dateCloture,
  });

  factory LotModel.fromJson(Map<String, dynamic> json) {
    return LotModel(
      id: json['id']?.toString() ?? '',
      code: json['code'] as String? ?? '',
      filiere: json['filiere'] as String? ?? '',
      espece: json['espece'] as String? ?? '',
      emplacementId: json['emplacementId']?.toString() ?? '',
      emplacementNom: json['emplacementNom'] as String? ?? '',
      effectifInitial: (json['effectifInitial'] as num?)?.toInt() ?? 0,
      effectifActuel: (json['effectifActuel'] as num?)?.toInt() ?? 0,
      effectifTransfere: (json['effectifTransfere'] as num?)?.toInt() ?? 0,
      dateDebut: parseApiDate(json['dateDebut']) ?? DateTime.now(),
      poidsMoyenInitial: (json['poidsMoyenInitial'] as num?)?.toDouble() ?? 0.0,
      fournisseur: json['fournisseur'] as String? ?? '',
      coutAchatFcfa: (json['coutAchatFcfa'] as num?)?.toDouble() ?? 0.0,
      statut: LotStatus.fromString(json['statut'] as String? ?? 'actif'),
      dateCreation: parseApiDate(json['dateCreation']) ?? DateTime.now(),
      dateCloture: parseApiDate(json['dateCloture']),
    );
  }

  factory LotModel.fromEntity(LotEntity entity) {
    return LotModel(
      id: entity.id,
      code: entity.code,
      filiere: entity.filiere,
      espece: entity.espece,
      emplacementId: entity.emplacementId,
      emplacementNom: entity.emplacementNom,
      effectifInitial: entity.effectifInitial,
      effectifActuel: entity.effectifActuel,
      effectifTransfere: entity.effectifTransfere,
      dateDebut: entity.dateDebut,
      poidsMoyenInitial: entity.poidsMoyenInitial,
      fournisseur: entity.fournisseur,
      coutAchatFcfa: entity.coutAchatFcfa,
      statut: entity.statut,
      dateCreation: entity.dateCreation,
      dateCloture: entity.dateCloture,
    );
  }
}
