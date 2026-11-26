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
    super.parentId,
    super.parentNom,
    super.calibreLe,
    super.enfants,
    super.affectations,
    super.effectifNonAffecte,
    super.tauxMortaliteServeur,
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
      parentId: json['parentId']?.toString(),
      parentNom: json['parentNom'] as String?,
      calibreLe: parseApiDate(json['calibreLe']),
      effectifNonAffecte: (json['effectifNonAffecte'] as num?)?.toInt() ?? 0,
      tauxMortaliteServeur: (json['tauxMortalite'] as num?)?.toDouble(),
      affectations: [
        for (final a in (json['affectations'] as List<dynamic>? ?? const []))
          LotAffectation(
            id: (a as Map<String, dynamic>)['id']?.toString() ?? '',
            emplacementId: a['emplacementId']?.toString() ?? '',
            emplacementNom: a['emplacementNom'] as String? ?? '',
            effectifInitial: (a['effectifInitial'] as num?)?.toInt() ?? 0,
            effectifActuel: (a['effectifActuel'] as num?)?.toInt() ?? 0,
          ),
      ],
      enfants: [
        for (final e in (json['enfants'] as List<dynamic>? ?? const []))
          LotEnfant(
            id: (e as Map<String, dynamic>)['id']?.toString() ?? '',
            nom: e['nom'] as String? ?? '',
            emplacementNom: e['emplacementNom'] as String? ?? '',
            effectifInitial: (e['effectifInitial'] as num?)?.toInt() ?? 0,
            effectifActuel: (e['effectifActuel'] as num?)?.toInt() ?? 0,
            statut: LotStatus.fromString(e['statut'] as String? ?? 'actif'),
          ),
      ],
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
      parentId: entity.parentId,
      parentNom: entity.parentNom,
      calibreLe: entity.calibreLe,
      enfants: entity.enfants,
      affectations: entity.affectations,
      effectifNonAffecte: entity.effectifNonAffecte,
      tauxMortaliteServeur: entity.tauxMortaliteServeur,
    );
  }
}
