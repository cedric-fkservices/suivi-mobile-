import 'package:aqua_gestion/core/utils/result.dart';
import 'package:aqua_gestion/features/activities/domain/entities/activity_entity.dart';
import 'package:aqua_gestion/features/activities/domain/entities/activity_template_entity.dart';
import 'package:aqua_gestion/features/activities/domain/entities/agent_stats_entity.dart';
import 'package:aqua_gestion/features/activities/domain/entities/planning_entity.dart';

enum ProofSubmission { envoyee, enAttente }

class PendingProofInfo {
  final String activityId;
  final String titre;
  final DateTime realiseeLe;

  const PendingProofInfo({
    required this.activityId,
    required this.titre,
    required this.realiseeLe,
  });
}

abstract class ActivityRepository {
  Future<Result<ActivityEntity>> createActivity({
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

  Stream<List<ActivityEntity>> get getActivitiesStream;

  Future<Result<ActivityEntity>> showActivity({required String id});

  Future<Result<void>> updateActivity({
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

  Future<Result<void>> deleteActivity({required String id});

  Future<Result<void>> startActivity({required String id});

  Future<Result<ProofSubmission>> submitProof({
    required String id,
    required String titre,
    List<int>? photo,
    String? commentaireAgent,
    int? grammesReels,
    String? motifNourrissage,
    int? nombreMorts,
    double? poidsTotalKg,
    int? nombrePesees,
    String? produitId,
    double? quantiteProduit,
  });

  Future<int> flushPendingProofs();

  Stream<List<PendingProofInfo>> get pendingProofsStream;

  Future<Result<void>> validateProof({required String id});

  Future<Result<void>> rejectProof({required String id, required String motif});

  Future<Result<void>> cancelActivity({required String id});

  Future<Result<void>> restoreActivity({required String id});

  Stream<List<ActivityTemplateEntity>> get getTemplatesStream;

  Future<Result<void>> updateTemplate({
    required String id,
    bool? actif,
    DateTime? dateFin,
    bool clearDateFin = false,
    String? agentId,
    String? heure,
  });

  Future<Result<void>> deleteTemplate({required String id});

  Future<Result<List<ActivityTypeEntity>>> getActivityTypes();

  Future<Result<AgentStatsEntity>> getAgentStats({DateTime? du, DateTime? au});

  Stream<PlanningSemaine> planningStream(DateTime jour);
}
