import 'package:equatable/equatable.dart';

enum ActivityStatus {
  planifiee,
  enCours,
  realisee,
  annulee;

  static ActivityStatus fromString(String value) {
    return ActivityStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => ActivityStatus.planifiee,
    );
  }
}

class ActivityEntity extends Equatable {
  final String id;
  final String type;
  final String titre;
  final String instructions;
  final String lot;
  final String emplacement;
  final DateTime heurePrevue;
  final ActivityStatus status;
  final String agentId;
  final String agentNom;
  final String creeParUid;
  final DateTime dateCreation;
  final bool photoPreuveObligatoire;
  final bool repetitionActive;
  final String? preuvePhotoUrl;
  final String? commentaireAgent;
  final DateTime? dateRealisation;

  final String? lotId;
  final String? emplacementId;
  final String? activityTemplateId;

  final DateTime? preuveValideeLe;

  final String? motifRefus;
  final int nbRefus;

  final bool enAttenteEnvoi;

  const ActivityEntity({
    required this.id,
    required this.type,
    required this.titre,
    required this.instructions,
    required this.lot,
    required this.emplacement,
    required this.heurePrevue,
    required this.status,
    required this.agentId,
    required this.agentNom,
    required this.creeParUid,
    required this.dateCreation,
    required this.photoPreuveObligatoire,
    required this.repetitionActive,
    this.preuvePhotoUrl,
    this.commentaireAgent,
    this.dateRealisation,
    this.lotId,
    this.emplacementId,
    this.activityTemplateId,
    this.preuveValideeLe,
    this.motifRefus,
    this.nbRefus = 0,
    this.enAttenteEnvoi = false,
  });

  bool get estClose =>
      status == ActivityStatus.realisee || status == ActivityStatus.annulee;

  bool get estEnRetard => !estClose && heurePrevue.isBefore(DateTime.now());

  bool get estARefaire => !estClose && motifRefus != null;

  bool get preuveAVerifier =>
      status == ActivityStatus.realisee &&
      preuveValideeLe == null &&
      !enAttenteEnvoi;

  String get lieu => [lot, emplacement].where((s) => s.isNotEmpty).join(' · ');

  ActivityEntity copyWith({
    ActivityStatus? status,
    DateTime? dateRealisation,
    String? commentaireAgent,
    bool? enAttenteEnvoi,
  }) {
    return ActivityEntity(
      id: id,
      type: type,
      titre: titre,
      instructions: instructions,
      lot: lot,
      emplacement: emplacement,
      heurePrevue: heurePrevue,
      status: status ?? this.status,
      agentId: agentId,
      agentNom: agentNom,
      creeParUid: creeParUid,
      dateCreation: dateCreation,
      photoPreuveObligatoire: photoPreuveObligatoire,
      repetitionActive: repetitionActive,
      preuvePhotoUrl: preuvePhotoUrl,
      commentaireAgent: commentaireAgent ?? this.commentaireAgent,
      dateRealisation: dateRealisation ?? this.dateRealisation,
      lotId: lotId,
      emplacementId: emplacementId,
      activityTemplateId: activityTemplateId,
      preuveValideeLe: preuveValideeLe,
      motifRefus: motifRefus,
      nbRefus: nbRefus,
      enAttenteEnvoi: enAttenteEnvoi ?? this.enAttenteEnvoi,
    );
  }

  @override
  List<Object?> get props => [
    id,
    type,
    titre,
    instructions,
    lot,
    emplacement,
    heurePrevue,
    status,
    agentId,
    agentNom,
    creeParUid,
    dateCreation,
    photoPreuveObligatoire,
    repetitionActive,
    preuvePhotoUrl,
    commentaireAgent,
    dateRealisation,
    lotId,
    emplacementId,
    activityTemplateId,
    preuveValideeLe,
    motifRefus,
    nbRefus,
    enAttenteEnvoi,
  ];
}
