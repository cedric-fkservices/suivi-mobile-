import '../../domain/entities/activity_template_entity.dart';
import 'activity_model.dart';

class ActivityTemplateModel extends ActivityTemplateEntity {
  const ActivityTemplateModel({
    required super.id,
    required super.type,
    required super.titre,
    super.lot,
    super.emplacement,
    required super.agentId,
    required super.agentNom,
    required super.heure,
    required super.frequence,
    required super.joursSemaine,
    required super.dateDebut,
    super.dateFin,
    required super.actif,
    required super.libelleFrequence,
    required super.nbOccurrences,
  });

  factory ActivityTemplateModel.fromJson(Map<String, dynamic> json) {
    return ActivityTemplateModel(
      id: json['id']?.toString() ?? '',
      type: json['type'] as String? ?? '',
      titre: json['titre'] as String? ?? '',
      lot: json['lot'] as String?,
      emplacement: json['emplacement'] as String?,
      agentId: json['agentId']?.toString() ?? '',
      agentNom: json['agentNom'] as String? ?? '',
      heure: json['heure'] as String? ?? '00:00:00',
      frequence: Frequence.fromString(
        json['frequence'] as String? ?? 'quotidienne',
      ),
      joursSemaine: (json['joursSemaine'] as List<dynamic>? ?? const [])
          .map((j) => (j as num).toInt())
          .toList(),
      dateDebut: parseApiDate(json['dateDebut']) ?? DateTime.now(),
      dateFin: parseApiDate(json['dateFin']),
      actif: json['actif'] as bool? ?? true,
      libelleFrequence: json['libelleFrequence'] as String? ?? '',
      nbOccurrences: (json['nbOccurrences'] as num?)?.toInt() ?? 0,
    );
  }
}
