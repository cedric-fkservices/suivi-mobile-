import 'dart:async';

import 'package:aqua_gestion/core/error/exceptions.dart';
import 'package:aqua_gestion/core/error/failures.dart';
import 'package:aqua_gestion/core/utils/result.dart';
import 'package:aqua_gestion/features/activities/data/datasources/activity_remote_data_source.dart';
import 'package:aqua_gestion/features/activities/data/datasources/proof_queue.dart';
import 'package:aqua_gestion/features/activities/domain/entities/activity_entity.dart';
import 'package:aqua_gestion/features/activities/domain/entities/activity_template_entity.dart';
import 'package:aqua_gestion/features/activities/domain/entities/agent_stats_entity.dart';
import 'package:aqua_gestion/features/activities/domain/entities/planning_entity.dart';
import 'package:aqua_gestion/features/activities/domain/repositories/activity_repository.dart';

class ActivityRepositoryImpl implements ActivityRepository {
  final ActivityRemoteDataSource remoteDataSource;
  final ProofQueue proofQueue;

  ActivityRepositoryImpl({
    required this.remoteDataSource,
    required this.proofQueue,
  });

  Future<Result<T>> _run<T>(
    Future<T> Function() call,
    String erreurInattendue,
  ) async {
    try {
      return Success(await call());
    } on NetworkException catch (e) {
      return ResultFailure(NetworkFailure(e.message));
    } on NotFoundException catch (e) {
      return ResultFailure(NotFoundFailure(e.message));
    } on PermissionException catch (e) {
      return ResultFailure(PermissionFailure(e.message));
    } on ValidationException catch (e) {
      return ResultFailure(ValidationFailure(e.message));
    } on AuthException catch (e) {
      return ResultFailure(AuthFailure(e.message));
    } on ServerException catch (e) {
      return ResultFailure(ServerFailure(e.message));
    } catch (e) {
      return ResultFailure(ServerFailure(erreurInattendue));
    }
  }

  @override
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
  }) => _run(
    () => remoteDataSource.createActivity(
      type: type,
      titre: titre,
      instructions: instructions,
      lotId: lotId,
      emplacementId: emplacementId,
      heurePrevue: heurePrevue,
      agentId: agentId,
      autresAgentIds: autresAgentIds,
      photoPreuveObligatoire: photoPreuveObligatoire,
      dureeMinutes: dureeMinutes,
      repetition: repetition,
    ),
    'Une erreur inattendue est survenue lors de la création de l\'activité.',
  );

  @override
  Stream<List<ActivityEntity>> get getActivitiesStream {
    final distant = remoteDataSource.getActivitiesStream.asyncMap((
      activites,
    ) async {
      if ((await proofQueue.all()).isNotEmpty) await flushPendingProofs();
      return activites;
    });

    late StreamController<List<ActivityEntity>> controller;
    List<ActivityEntity>? dernieres;
    List<PendingProof> file = const [];
    StreamSubscription<List<ActivityEntity>>? subDistant;
    StreamSubscription<List<PendingProof>>? subFile;

    void emettre() {
      if (dernieres == null || controller.isClosed) return;
      final parId = {for (final p in file) p.activityId: p};
      controller.add([
        for (final a in dernieres!)
          if (parId[a.id] case final p? when !a.estClose)
            a.copyWith(
              status: ActivityStatus.realisee,
              dateRealisation: p.realiseeLe,
              commentaireAgent: p.commentaire,
              enAttenteEnvoi: true,
            )
          else
            a,
      ]);
    }

    controller = StreamController<List<ActivityEntity>>(
      onListen: () {
        subFile = proofQueue.watch().listen((f) {
          file = f;
          emettre();
        });
        subDistant = distant.listen((a) {
          dernieres = a;
          emettre();
        }, onError: controller.addError);
      },
      onCancel: () async {
        await subDistant?.cancel();
        await subFile?.cancel();
      },
    );
    return controller.stream;
  }

  @override
  Future<Result<ActivityEntity>> showActivity({required String id}) => _run(
    () => remoteDataSource.showActivity(id: id),
    'Une erreur inattendue est survenue lors de la lecture de l\'activité.',
  );

  @override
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
  }) => _run(
    () => remoteDataSource.updateActivity(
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
    'Erreur inattendue lors de la modification de l\'activité.',
  );

  @override
  Future<Result<void>> deleteActivity({required String id}) => _run(
    () => remoteDataSource.deleteActivity(id: id),
    'Une erreur inattendue est survenue lors de la suppression de l\'activité.',
  );

  @override
  Future<Result<void>> startActivity({required String id}) => _run(
    () => remoteDataSource.startActivity(id: id),
    'Erreur inattendue au démarrage de l\'activité.',
  );

  @override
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
  }) async {
    final realiseeLe = DateTime.now();
    try {
      await remoteDataSource.submitProof(
        id: id,
        photo: photo,
        commentaireAgent: commentaireAgent,
        grammesReels: grammesReels,
        motifNourrissage: motifNourrissage,
        nombreMorts: nombreMorts,
        poidsTotalKg: poidsTotalKg,
        nombrePesees: nombrePesees,
        produitId: produitId,
        quantiteProduit: quantiteProduit,
      );
      return const Success(ProofSubmission.envoyee);
    } on NetworkException {
      await proofQueue.add(
        PendingProof(
          activityId: id,
          titre: titre,
          photo: photo,
          commentaire: commentaireAgent,
          grammesReels: grammesReels,
          motifNourrissage: motifNourrissage,
          nombreMorts: nombreMorts,
          poidsTotalKg: poidsTotalKg,
          nombrePesees: nombrePesees,
          produitId: produitId,
          quantiteProduit: quantiteProduit,
          realiseeLe: realiseeLe,
        ),
      );
      return const Success(ProofSubmission.enAttente);
    } on ValidationException catch (e) {
      return ResultFailure(ValidationFailure(e.message));
    } on PermissionException catch (e) {
      return ResultFailure(PermissionFailure(e.message));
    } on NotFoundException catch (e) {
      return ResultFailure(NotFoundFailure(e.message));
    } on AuthException catch (e) {
      return ResultFailure(AuthFailure(e.message));
    } on ServerException catch (e) {
      return ResultFailure(ServerFailure(e.message));
    } catch (e) {
      return const ResultFailure(
        ServerFailure(
          'Une erreur inattendue est survenue lors de la validation de l\'activité.',
        ),
      );
    }
  }

  bool _flushEnCours = false;

  @override
  Future<int> flushPendingProofs() async {
    if (_flushEnCours) return (await proofQueue.all()).length;
    _flushEnCours = true;
    try {
      for (final preuve in [...await proofQueue.all()]) {
        try {
          await remoteDataSource.submitProof(
            id: preuve.activityId,
            photo: preuve.photo,
            commentaireAgent: preuve.commentaire,
            realiseeLe: preuve.realiseeLe,
            grammesReels: preuve.grammesReels,
            motifNourrissage: preuve.motifNourrissage,
            nombreMorts: preuve.nombreMorts,
            poidsTotalKg: preuve.poidsTotalKg,
            nombrePesees: preuve.nombrePesees,
            produitId: preuve.produitId,
            quantiteProduit: preuve.quantiteProduit,
          );
          await proofQueue.remove(preuve.activityId);
        } on NetworkException {
          break;
        } on AuthException {
          break;
        } on PermissionException {
          await proofQueue.remove(preuve.activityId);
        } on NotFoundException {
          await proofQueue.remove(preuve.activityId);
        } on ValidationException {
          await proofQueue.remove(preuve.activityId);
        } on ServerException {
          continue;
        } catch (_) {
          await proofQueue.remove(preuve.activityId);
        }
      }
      return (await proofQueue.all()).length;
    } finally {
      _flushEnCours = false;
    }
  }

  @override
  Stream<List<PendingProofInfo>> get pendingProofsStream =>
      proofQueue.watch().map(
        (file) => [
          for (final p in file)
            PendingProofInfo(
              activityId: p.activityId,
              titre: p.titre,
              realiseeLe: p.realiseeLe,
            ),
        ],
      );

  @override
  Future<Result<void>> validateProof({required String id}) => _run(
    () => remoteDataSource.validateProof(id: id),
    'Erreur inattendue lors de la validation de la preuve.',
  );

  @override
  Future<Result<void>> rejectProof({
    required String id,
    required String motif,
  }) => _run(
    () => remoteDataSource.rejectProof(id: id, motif: motif),
    'Erreur inattendue lors du refus de la preuve.',
  );

  @override
  Future<Result<void>> cancelActivity({required String id}) => _run(
    () => remoteDataSource.cancelActivity(id: id),
    'Erreur inattendue lors de l\'annulation.',
  );

  @override
  Future<Result<void>> restoreActivity({required String id}) => _run(
    () => remoteDataSource.restoreActivity(id: id),
    'Erreur inattendue lors du rétablissement.',
  );

  @override
  Stream<List<ActivityTemplateEntity>> get getTemplatesStream =>
      remoteDataSource.getTemplatesStream;

  @override
  Future<Result<void>> updateTemplate({
    required String id,
    bool? actif,
    DateTime? dateFin,
    bool clearDateFin = false,
    String? agentId,
    String? heure,
  }) => _run(
    () => remoteDataSource.updateTemplate(
      id: id,
      actif: actif,
      dateFin: dateFin,
      clearDateFin: clearDateFin,
      agentId: agentId,
      heure: heure,
    ),
    'Erreur inattendue lors de la modification de la répétition.',
  );

  @override
  Future<Result<void>> deleteTemplate({required String id}) => _run(
    () => remoteDataSource.deleteTemplate(id: id),
    'Erreur inattendue lors de la suppression de la répétition.',
  );

  @override
  Future<Result<List<ActivityTypeEntity>>> getActivityTypes() => _run(
    remoteDataSource.getActivityTypes,
    'Impossible de charger les types d\'activités.',
  );

  @override
  Future<Result<AgentStatsEntity>> getAgentStats({
    DateTime? du,
    DateTime? au,
  }) => _run(
    () => remoteDataSource.getAgentStats(du: du, au: au),
    'Impossible de charger les statistiques.',
  );

  @override
  Stream<PlanningSemaine> planningStream(DateTime jour) =>
      remoteDataSource.planningStream(jour);
}
