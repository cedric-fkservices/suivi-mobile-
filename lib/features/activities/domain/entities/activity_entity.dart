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
  final int? consigneGrammes;
  final String? consigneBols;
  final bool releveMorts;
  final bool relevePesee;
  final bool sortieProduit;
  final bool saisieParPatron;

  /// Minuteur : temps accordé une fois l'activité lancée (null = sans limite).
  final int? dureeMinutes;

  /// Heure à laquelle l'agent a lancé l'activité.
  final DateTime? demarreeLe;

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
    this.consigneGrammes,
    this.consigneBols,
    this.releveMorts = false,
    this.relevePesee = false,
    this.sortieProduit = false,
    this.saisieParPatron = false,
    this.dureeMinutes,
    this.demarreeLe,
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

  /// Heure limite du minuteur ; null tant que l'activité n'est pas lancée.
  DateTime? get limiteLe => dureeMinutes != null && demarreeLe != null
      ? demarreeLe!.add(Duration(minutes: dureeMinutes!))
      : null;

  /// Temps qu'il reste à l'agent (négatif si dépassé) ; null sans minuteur lancé.
  Duration? get tempsRestant => limiteLe?.difference(DateTime.now());

  /// « 45 min », « 1 h 30 » : le temps accordé, lisible.
  static String libelleDuree(int minutes) => minutes < 60
      ? '$minutes min'
      : '${minutes ~/ 60} h${minutes % 60 == 0 ? '' : ' ${(minutes % 60).toString().padLeft(2, '0')}'}';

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
      consigneGrammes: consigneGrammes,
      consigneBols: consigneBols,
      releveMorts: releveMorts,
      relevePesee: relevePesee,
      sortieProduit: sortieProduit,
      saisieParPatron: saisieParPatron,
      dureeMinutes: dureeMinutes,
      demarreeLe: demarreeLe,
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
    consigneGrammes,
    consigneBols,
    releveMorts,
    relevePesee,
    sortieProduit,
    saisieParPatron,
    dureeMinutes,
    demarreeLe,
    enAttenteEnvoi,
  ];
}
