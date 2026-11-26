import 'package:aqua_gestion/core/error/failures.dart';
import 'package:aqua_gestion/core/providers/api_providers.dart';
import 'package:aqua_gestion/core/utils/result.dart';
import 'package:aqua_gestion/features/activities/data/datasources/activity_remote_data_source.dart';
import 'package:aqua_gestion/features/activities/data/datasources/proof_queue.dart';
import 'package:aqua_gestion/features/activities/data/repositories/activity_repository_impl.dart';
import 'package:aqua_gestion/features/activities/domain/entities/activity_entity.dart';
import 'package:aqua_gestion/features/activities/domain/entities/activity_template_entity.dart';
import 'package:aqua_gestion/features/activities/domain/entities/agent_stats_entity.dart';
import 'package:aqua_gestion/features/activities/domain/entities/planning_entity.dart';
import 'package:aqua_gestion/features/activities/domain/repositories/activity_repository.dart';
import 'package:aqua_gestion/features/activities/domain/usecases/create_activity_usecase.dart';
import 'package:aqua_gestion/features/activities/domain/usecases/delete_activity_usecase.dart';
import 'package:aqua_gestion/features/activities/domain/usecases/submit_proof_usecase.dart';
import 'package:aqua_gestion/features/auth/presentation/providers/auth_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final activityRemoteDataSourceProvider = Provider<ActivityRemoteDataSource>((
  ref,
) {
  return ActivityRemoteDataSourceImpl(client: ref.watch(apiClientProvider));
});

final proofQueueProvider = Provider<ProofQueue>((ref) => ProofQueue());

final activityRepositoryProvider = Provider<ActivityRepository>((ref) {
  return ActivityRepositoryImpl(
    remoteDataSource: ref.watch(activityRemoteDataSourceProvider),
    proofQueue: ref.watch(proofQueueProvider),
  );
});

final getActivitiesStreamProvider = StreamProvider<List<ActivityEntity>>((ref) {
  ref.watch(authStateChangesProvider.select((s) => s.value?.uid));
  return ref.watch(activityRepositoryProvider).getActivitiesStream;
});

final activityByIdProvider =
    Provider.family<AsyncValue<ActivityEntity>, String>((ref, id) {
      return ref.watch(getActivitiesStreamProvider).whenData((activities) {
        return activities.firstWhere(
          (a) => a.id == id,
          orElse: () => throw const NotFoundFailure(
            'Activité introuvable (supprimée ou annulée).',
          ),
        );
      });
    });

final myActivitiesStreamProvider = Provider<AsyncValue<List<ActivityEntity>>>((
  ref,
) {
  final userId = ref.watch(authStateChangesProvider).value?.uid;
  return ref
      .watch(getActivitiesStreamProvider)
      .whenData(
        (activities) => activities.where((a) => a.agentId == userId).toList(),
      );
});

final pendingSyncStreamProvider = StreamProvider<List<PendingProofInfo>>((ref) {
  return ref.watch(activityRepositoryProvider).pendingProofsStream;
});

final activityTemplatesStreamProvider =
    StreamProvider<List<ActivityTemplateEntity>>((ref) {
      ref.watch(authStateChangesProvider.select((s) => s.value?.uid));
      return ref.watch(activityRepositoryProvider).getTemplatesStream;
    });

final activityTypesProvider = FutureProvider<List<ActivityTypeEntity>>((
  ref,
) async {
  final result = await ref.watch(activityRepositoryProvider).getActivityTypes();
  return result.when(success: (types) => types, failure: (f) => throw f);
});

final agentStatsProvider =
    FutureProvider.family<AgentStatsEntity, (DateTime, DateTime)>((
      ref,
      periode,
    ) async {
      final result = await ref
          .watch(activityRepositoryProvider)
          .getAgentStats(du: periode.$1, au: periode.$2);
      return result.when(success: (stats) => stats, failure: (f) => throw f);
    });

final planningProvider = StreamProvider.family<PlanningSemaine, DateTime>(
  (ref, jour) => ref.watch(activityRepositoryProvider).planningStream(jour),
);

final createActivityUseCaseProvider = Provider<CreateActivityUsecase>((ref) {
  return CreateActivityUsecase(
    repository: ref.watch(activityRepositoryProvider),
  );
});

final deleteActivityUseCaseProvider = Provider<DeleteActivityUseCase>((ref) {
  return DeleteActivityUseCase(
    repository: ref.watch(activityRepositoryProvider),
  );
});

final submitProofUseCaseProvider = Provider<SubmitProofUsecase>((ref) {
  return SubmitProofUsecase(repository: ref.watch(activityRepositoryProvider));
});

class ActivityController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  ActivityRepository get _repository => ref.read(activityRepositoryProvider);

  Future<T?> _action<T>(Future<Result<T>> Function() call) async {
    state = const AsyncValue.loading();
    final result = await call();
    return result.when(
      success: (value) {
        state = const AsyncValue.data(null);
        return value;
      },
      failure: (failure) {
        state = AsyncValue.error(failure.message, StackTrace.current);
        return null;
      },
    );
  }

  Future<bool> _ok(Future<Result<void>> Function() call) async {
    state = const AsyncValue.loading();
    final result = await call();
    return result.when(
      success: (_) {
        state = const AsyncValue.data(null);
        return true;
      },
      failure: (failure) {
        state = AsyncValue.error(failure.message, StackTrace.current);
        return false;
      },
    );
  }

  Future<bool> createActivity({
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
  }) {
    return _ok(
      () => ref
          .read(createActivityUseCaseProvider)
          .call(
            CreateActivityParams(
              type: type,
              titre: titre,
              instructions: instructions,
              agentId: agentId,
              autresAgentIds: autresAgentIds,
              emplacementId: emplacementId,
              heurePrevue: heurePrevue,
              lotId: lotId,
              photoPreuveObligatoire: photoPreuveObligatoire,
              dureeMinutes: dureeMinutes,
              repetition: repetition,
            ),
          ),
    );
  }

  Future<bool> deleteActivity(String activityId) =>
      _ok(() => ref.read(deleteActivityUseCaseProvider).call(activityId));

  Future<ProofSubmission?> submitProof({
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
  }) {
    return _action(
      () => ref
          .read(submitProofUseCaseProvider)
          .call(
            SubmitProofParams(
              id: id,
              titre: titre,
              photo: photo,
              commentaireAgent: commentaireAgent,
              grammesReels: grammesReels,
              motifNourrissage: motifNourrissage,
              nombreMorts: nombreMorts,
              poidsTotalKg: poidsTotalKg,
              nombrePesees: nombrePesees,
              produitId: produitId,
              quantiteProduit: quantiteProduit,
            ),
          ),
    );
  }

  Future<bool> startActivity(String id) =>
      _ok(() => _repository.startActivity(id: id));

  Future<bool> updateActivity({
    required String id,
    String? type,
    String? titre,
    String? instructions,
    String? lotId,
    String? emplacementId,
    DateTime? heurePrevue,
    String? agentId,
    bool? photoPreuveObligatoire,
  }) {
    return _ok(
      () => _repository.updateActivity(
        id: id,
        type: type,
        titre: titre,
        instructions: instructions,
        lotId: lotId,
        emplacementId: emplacementId,
        heurePrevue: heurePrevue,
        agentId: agentId,
        photoPreuveObligatoire: photoPreuveObligatoire,
      ),
    );
  }

  Future<bool> validateProof(String id) =>
      _ok(() => _repository.validateProof(id: id));

  Future<bool> rejectProof(String id, String motif) =>
      _ok(() => _repository.rejectProof(id: id, motif: motif));

  Future<bool> cancelActivity(String id) =>
      _ok(() => _repository.cancelActivity(id: id));

  Future<bool> restoreActivity(String id) =>
      _ok(() => _repository.restoreActivity(id: id));

  Future<bool> updateTemplate({
    required String id,
    bool? actif,
    DateTime? dateFin,
    bool clearDateFin = false,
    String? agentId,
    String? heure,
  }) {
    return _ok(
      () => _repository.updateTemplate(
        id: id,
        actif: actif,
        dateFin: dateFin,
        clearDateFin: clearDateFin,
        agentId: agentId,
        heure: heure,
      ),
    );
  }

  Future<bool> deleteTemplate(String id) =>
      _ok(() => _repository.deleteTemplate(id: id));
}

final activityControllerProvider =
    AsyncNotifierProvider<ActivityController, void>(ActivityController.new);
