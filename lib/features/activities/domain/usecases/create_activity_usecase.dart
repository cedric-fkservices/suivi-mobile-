import 'package:aqua_gestion/core/usecase/usecase.dart';
import 'package:aqua_gestion/core/utils/result.dart';
import 'package:aqua_gestion/features/activities/domain/entities/activity_entity.dart';
import 'package:aqua_gestion/features/activities/domain/entities/activity_template_entity.dart';
import 'package:aqua_gestion/features/activities/domain/repositories/activity_repository.dart';

class CreateActivityParams {
  final String type;
  final String titre;
  final String instructions;
  final String? lotId;
  final String? emplacementId;
  final DateTime heurePrevue;
  final String agentId;
  final List<String> autresAgentIds;
  final bool photoPreuveObligatoire;
  final int? dureeMinutes;

  final RepetitionParams? repetition;

  const CreateActivityParams({
    required this.type,
    required this.titre,
    required this.instructions,
    required this.agentId,
    this.autresAgentIds = const [],
    this.emplacementId,
    required this.heurePrevue,
    this.lotId,
    required this.photoPreuveObligatoire,
    this.dureeMinutes,
    this.repetition,
  });
}

class CreateActivityUsecase
    implements UseCase<ActivityEntity, CreateActivityParams> {
  final ActivityRepository repository;

  const CreateActivityUsecase({required this.repository});

  @override
  Future<Result<ActivityEntity>> call(CreateActivityParams params) {
    return repository.createActivity(
      type: params.type,
      titre: params.titre,
      instructions: params.instructions,
      lotId: params.lotId,
      emplacementId: params.emplacementId,
      heurePrevue: params.heurePrevue,
      agentId: params.agentId,
      autresAgentIds: params.autresAgentIds,
      photoPreuveObligatoire: params.photoPreuveObligatoire,
      dureeMinutes: params.dureeMinutes,
      repetition: params.repetition,
    );
  }
}
