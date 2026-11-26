import '../../../../core/network/api_client.dart';
import '../../../../core/network/polling_stream.dart';
import '../../domain/entities/activity_template_entity.dart';
import '../../domain/entities/agent_stats_entity.dart';
import '../../domain/entities/planning_entity.dart';
import '../models/activity_model.dart';
import '../models/activity_template_model.dart';

String _jour(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

abstract class ActivityRemoteDataSource {
  Future<ActivityModel> createActivity({
    required String type,
    required String titre,
    required String instructions,
    String? lotId,
    String? emplacementId,
    required DateTime heurePrevue,
    required String agentId,
    List<String> autresAgentIds = const [],
    required bool photoPreuveObligatoire,
    int? dureeMinutes,
    RepetitionParams? repetition,
  });

  Stream<List<ActivityModel>> get getActivitiesStream;

  Future<ActivityModel> showActivity({required String id});

  Future<ActivityModel> updateActivity({
    required String id,
    String? type,
    String? titre,
    String? instructions,
    String? lotId,
    String? emplacementId,
    DateTime? heurePrevue,
    String? agentId,
    bool? photoPreuveObligatoire,
  });

  Future<void> deleteActivity({required String id});

  Future<void> startActivity({required String id});

  Future<void> submitProof({
    required String id,
    List<int>? photo,
    String? commentaireAgent,
    DateTime? realiseeLe,
    int? grammesReels,
    String? motifNourrissage,
    int? nombreMorts,
    double? poidsTotalKg,
    int? nombrePesees,
    String? produitId,
    double? quantiteProduit,
  });

  Future<void> validateProof({required String id});

  Future<void> rejectProof({required String id, required String motif});

  Future<void> cancelActivity({required String id});

  Future<void> restoreActivity({required String id});

  Stream<List<ActivityTemplateModel>> get getTemplatesStream;

  Future<void> updateTemplate({
    required String id,
    bool? actif,
    DateTime? dateFin,
    bool clearDateFin = false,
    String? agentId,
    String? heure,
  });

  Future<void> deleteTemplate({required String id});

  Future<List<ActivityTypeEntity>> getActivityTypes();

  Future<AgentStatsEntity> getAgentStats({DateTime? du, DateTime? au});

  Stream<PlanningSemaine> planningStream(DateTime jour);
}

class ActivityRemoteDataSourceImpl implements ActivityRemoteDataSource {
  ActivityRemoteDataSourceImpl({required this.client});

  final ApiClient client;

  ActivityModel _activite(dynamic json) =>
      ActivityModel.fromJson(unwrap<Map<String, dynamic>>(json));

  void _changed() => client.notifyChanged(ApiResources.activities);

  @override
  Future<ActivityModel> createActivity({
    required String type,
    required String titre,
    required String instructions,
    String? lotId,
    String? emplacementId,
    required DateTime heurePrevue,
    required String agentId,
    List<String> autresAgentIds = const [],
    required bool photoPreuveObligatoire,
    int? dureeMinutes,
    RepetitionParams? repetition,
  }) async {
    final json = await client.post(
      '/activities',
      body: {
        'type': type,
        'titre': titre,
        'instructions': instructions,
        'lot_id': ?lotId,
        'emplacement_id': ?emplacementId,
        'heure_prevue': heurePrevue.toIso8601String(),
        'agent_id': agentId,
        if (autresAgentIds.isNotEmpty)
          'agent_ids': [agentId, ...autresAgentIds].map(int.parse).toList(),
        'photo_preuve_obligatoire': photoPreuveObligatoire,
        'duree_minutes': ?dureeMinutes,
        if (repetition != null)
          'repetition': {
            'frequence': repetition.frequence.name,
            if (repetition.frequence == Frequence.hebdomadaire)
              'jours_semaine': repetition.joursSemaine,
            if (repetition.dateFin != null)
              'date_fin': _jour(repetition.dateFin!),
          },
      },
    );
    _changed();
    if (repetition != null) client.notifyChanged(ApiResources.templates);
    return _activite(json);
  }

  @override
  Stream<List<ActivityModel>> get getActivitiesStream {
    return pollingStream(
      client: client,
      resources: {ApiResources.activities},
      fetch: () async {
        final json = await client.get(
          '/activities',
          query: {'inclureAnnulees': '1'},
        );
        return unwrap<List<dynamic>>(json)
            .map((a) => ActivityModel.fromJson(a as Map<String, dynamic>))
            .toList();
      },
    );
  }

  @override
  Future<ActivityModel> showActivity({required String id}) async =>
      _activite(await client.get('/activities/$id'));

  @override
  Future<ActivityModel> updateActivity({
    required String id,
    String? type,
    String? titre,
    String? instructions,
    String? lotId,
    String? emplacementId,
    DateTime? heurePrevue,
    String? agentId,
    bool? photoPreuveObligatoire,
  }) async {
    final json = await client.patch(
      '/activities/$id',
      body: {
        'type': ?type,
        'titre': ?titre,
        'instructions': ?instructions,
        'lot_id': ?lotId,
        'emplacement_id': ?emplacementId,
        if (heurePrevue != null) 'heure_prevue': heurePrevue.toIso8601String(),
        'agent_id': ?agentId,
        'photo_preuve_obligatoire': ?photoPreuveObligatoire,
      },
    );
    _changed();
    return _activite(json);
  }

  @override
  Future<void> deleteActivity({required String id}) async {
    await client.delete('/activities/$id');
    _changed();
  }

  @override
  Future<void> startActivity({required String id}) async {
    await client.post('/activities/$id/start');
    _changed();
  }

  @override
  Future<void> submitProof({
    required String id,
    List<int>? photo,
    String? commentaireAgent,
    DateTime? realiseeLe,
    int? grammesReels,
    String? motifNourrissage,
    int? nombreMorts,
    double? poidsTotalKg,
    int? nombrePesees,
    String? produitId,
    double? quantiteProduit,
  }) async {
    await client.postMultipart(
      '/activities/$id/submit-proof',
      fields: {
        if (commentaireAgent != null && commentaireAgent.isNotEmpty)
          'commentaire': commentaireAgent,
        if (realiseeLe != null)
          'date_realisation': realiseeLe.toIso8601String(),
        if (grammesReels != null) 'grammes_reels': grammesReels.toString(),
        if (nombreMorts != null) 'nombre_morts': nombreMorts.toString(),
        if (poidsTotalKg != null) 'poids_total_kg': poidsTotalKg.toString(),
        if (nombrePesees != null) 'nombre_pesees': nombrePesees.toString(),
        'produit_id': ?produitId,
        if (quantiteProduit != null)
          'quantite_produit': quantiteProduit.toString(),
        if (motifNourrissage != null && motifNourrissage.isNotEmpty)
          'motif_nourrissage': motifNourrissage,
      },
      fileField: photo == null ? null : 'photo',
      fileBytes: photo,
      filename: 'preuve.jpg',
    );
    _changed();
  }

  @override
  Future<void> validateProof({required String id}) async {
    await client.post('/activities/$id/validate-proof');
    _changed();
  }

  @override
  Future<void> rejectProof({required String id, required String motif}) async {
    await client.post('/activities/$id/reject-proof', body: {'motif': motif});
    _changed();
  }

  @override
  Future<void> cancelActivity({required String id}) async {
    await client.post('/activities/$id/cancel');
    _changed();
  }

  @override
  Future<void> restoreActivity({required String id}) async {
    await client.post('/activities/$id/restore');
    _changed();
  }

  @override
  Stream<List<ActivityTemplateModel>> get getTemplatesStream {
    return pollingStream(
      client: client,
      resources: {ApiResources.templates},
      fetch: () async {
        final json = await client.get('/activity-templates');
        return unwrap<List<dynamic>>(json)
            .map(
              (t) => ActivityTemplateModel.fromJson(t as Map<String, dynamic>),
            )
            .toList();
      },
    );
  }

  @override
  Future<void> updateTemplate({
    required String id,
    bool? actif,
    DateTime? dateFin,
    bool clearDateFin = false,
    String? agentId,
    String? heure,
  }) async {
    await client.patch(
      '/activity-templates/$id',
      body: {
        'actif': ?actif,
        if (clearDateFin)
          'date_fin': null
        else if (dateFin != null)
          'date_fin': _jour(dateFin),
        'agent_id': ?agentId,
        'heure': ?heure,
      },
    );
    client.notifyChanged(ApiResources.templates);
  }

  @override
  Future<void> deleteTemplate({required String id}) async {
    await client.delete('/activity-templates/$id');
    client.notifyChanged(ApiResources.templates);
    _changed();
  }

  @override
  Future<List<ActivityTypeEntity>> getActivityTypes() async {
    final json = await client.get('/activity-types');
    return unwrap<List<dynamic>>(json)
        .map((t) => t as Map<String, dynamic>)
        .map(
          (t) => ActivityTypeEntity(
            id: t['id'].toString(),
            nom: t['nom'] as String,
            releveMorts: t['releveMorts'] as bool? ?? false,
            relevePesee: t['relevePesee'] as bool? ?? false,
            sortieAliment: t['sortieAliment'] as bool? ?? false,
            sortieProduit: t['sortieProduit'] as bool? ?? false,
          ),
        )
        .toList();
  }

  @override
  Future<AgentStatsEntity> getAgentStats({DateTime? du, DateTime? au}) async {
    final json = await client.get(
      '/stats/agents',
      query: {if (du != null) 'du': _jour(du), if (au != null) 'au': _jour(au)},
    );
    return AgentStatsEntity.fromJson(json as Map<String, dynamic>);
  }

  @override
  Stream<PlanningSemaine> planningStream(DateTime jour) {
    return pollingStream(
      client: client,
      resources: {ApiResources.activities, ApiResources.templates},
      fetch: () async {
        final json = await client.get(
          '/planning',
          query: {'semaine': _jour(jour)},
        ) as Map<String, dynamic>;
        return PlanningSemaine(
          lundi: parseApiDate(json['lundi']) ?? jour,
          entrees: (json['entrees'] as List<dynamic>).map((e) {
            final entree = e as Map<String, dynamic>;
            final activite = entree['activite'];
            return PlanningEntree(
              agentId: entree['agentId'] as String?,
              agentNom: entree['agentNom'] as String? ?? '',
              heurePrevue: parseApiDate(entree['heurePrevue']) ?? jour,
              titre: entree['titre'] as String? ?? '',
              lieu: entree['lieu'] as String?,
              bac: entree['bac'] as String?,
              prevue: entree['prevue'] == true,
              activite: activite is Map<String, dynamic>
                  ? ActivityModel.fromJson(activite)
                  : null,
            );
          }).toList(),
        );
      },
    );
  }
}
