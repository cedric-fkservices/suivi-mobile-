import '../../domain/entities/activity_entity.dart';

/// Date du serveur : l'heure est lue telle qu'elle est écrite (heure murale du serveur, comme sur le site), sans
/// conversion de fuseau. Un serveur en UTC ou à Douala (+01:00) affiche donc la même heure sur le téléphone.
DateTime? parseApiDate(dynamic value) {
  if (value is! String || value.isEmpty) return null;
  final mur = RegExp(r'^(\d{4}-\d{2}-\d{2})[T ](\d{2}:\d{2}(?::\d{2})?)').firstMatch(value);
  if (mur != null) return DateTime.parse('${mur.group(1)}T${mur.group(2)}');
  final d = DateTime.parse(value);
  return d.isUtc ? DateTime(d.year, d.month, d.day, d.hour, d.minute, d.second) : d;
}

class ActivityModel extends ActivityEntity {
  const ActivityModel({
    required super.id,
    required super.type,
    required super.titre,
    required super.instructions,
    required super.lot,
    required super.emplacement,
    required super.heurePrevue,
    required super.status,
    required super.agentId,
    required super.agentNom,
    required super.creeParUid,
    required super.dateCreation,
    required super.photoPreuveObligatoire,
    required super.repetitionActive,
    super.preuvePhotoUrl,
    super.commentaireAgent,
    super.dateRealisation,
    super.lotId,
    super.emplacementId,
    super.activityTemplateId,
    super.preuveValideeLe,
    super.motifRefus,
    super.nbRefus,
    super.consigneGrammes,
    super.consigneBols,
    super.releveMorts,
    super.relevePesee,
    super.sortieProduit,
    super.saisieParPatron,
    super.dureeMinutes,
    super.demarreeLe,
  });

  factory ActivityModel.fromJson(Map<String, dynamic> json) {
    return ActivityModel(
      id: json['id']?.toString() ?? '',
      type: json['type'] as String? ?? '',
      titre: json['titre'] as String? ?? '',
      instructions: json['instructions'] as String? ?? '',
      lot: json['lot'] as String? ?? '',
      emplacement: json['emplacement'] as String? ?? '',
      heurePrevue: parseApiDate(json['heurePrevue']) ?? DateTime.now(),
      status: ActivityStatus.fromString(
        json['status'] as String? ?? 'planifiee',
      ),
      agentId: json['agentId']?.toString() ?? '',
      agentNom: json['agentNom'] as String? ?? '',
      creeParUid: json['creeParUid']?.toString() ?? '',
      dateCreation: parseApiDate(json['dateCreation']) ?? DateTime.now(),
      photoPreuveObligatoire: json['photoPreuveObligatoire'] as bool? ?? false,
      repetitionActive: json['repetitionActive'] as bool? ?? false,
      preuvePhotoUrl: json['preuvePhotoUrl'] as String?,
      commentaireAgent: json['commentaireAgent'] as String?,
      dateRealisation: parseApiDate(json['dateRealisation']),
      lotId: json['lotId']?.toString(),
      emplacementId: json['emplacementId']?.toString(),
      activityTemplateId: json['activityTemplateId']?.toString(),
      preuveValideeLe: parseApiDate(json['preuveValideeLe']),
      motifRefus: json['motifRefus'] as String?,
      nbRefus: (json['nbRefus'] as num?)?.toInt() ?? 0,
      consigneGrammes: (json['consigneGrammes'] as num?)?.toInt(),
      consigneBols: json['consigneBols'] as String?,
      releveMorts: json['releveMorts'] as bool? ?? false,
      relevePesee: json['relevePesee'] as bool? ?? false,
      sortieProduit: json['sortieProduit'] as bool? ?? false,
      saisieParPatron: json['saisieParPatron'] as bool? ?? false,
      dureeMinutes: (json['dureeMinutes'] as num?)?.toInt(),
      demarreeLe: parseApiDate(json['demarreeLe']),
    );
  }
}
