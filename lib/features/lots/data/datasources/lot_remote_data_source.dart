import '../../../../core/network/api_client.dart';
import '../../../../core/network/polling_stream.dart';
import '../../domain/entities/calibrage_repartition.dart';
import '../../domain/entities/filiere_entity.dart';
import '../models/lot_model.dart';

abstract class LotRemoteDataSource {
  Future<LotModel> createLot({
    required String code,
    required String filiere,
    required String espece,
    required String emplacementId,
    required int effectifInitial,
    required DateTime dateDebut,
    required double poidsMoyenInitial,
    required String fournisseur,
    required double coutAchatFcfa,
  });

  Stream<List<LotModel>> get getLotsStream;

  Future<LotModel> showLot({required String id});

  Future<void> deleteLot({required String id});

  Future<void> closeLot({
    required String id,
    required int effectifFinal,
    String? affectationId,
  });

  Future<void> ajusterEffectif({
    required String id,
    required int effectif,
    String? motif,
  });

  Future<void> calibrerLot({
    required String lotOrigineId,
    required List<CalibrageRepartition> repartitions,
    int? effectifResteCompte,
    String? affectationId,
  });

  /// Tri simple : une quantité prise dans un bac et mise dans d'autres bacs, sans recomptage ni nouvelle phase.
  Future<void> trierLot({
    required String lotId,
    required String affectationId,
    required List<CalibrageRepartition> repartitions,
  });

  Future<void> affecter({
    required String lotId,
    required String emplacementId,
    required int effectif,
  });

  Future<List<FiliereEntity>> getFilieres();
}

class LotRemoteDataSourceImpl implements LotRemoteDataSource {
  LotRemoteDataSourceImpl({required this.client});

  final ApiClient client;

  void _changed() {
    client.notifyChanged(ApiResources.lots);
    client.notifyChanged(ApiResources.locations);
  }

  @override
  Future<LotModel> createLot({
    required String code,
    required String filiere,
    required String espece,
    required String emplacementId,
    required int effectifInitial,
    required DateTime dateDebut,
    required double poidsMoyenInitial,
    required String fournisseur,
    required double coutAchatFcfa,
  }) async {
    final json = await client.post(
      '/lots',
      body: {
        'code': code,
        'filiere': filiere,
        'espece': espece,
        if (emplacementId.isNotEmpty) 'emplacement_id': emplacementId,
        'effectif_initial': effectifInitial,
        'date_debut': dateDebut.toIso8601String(),
        'poids_moyen_initial': poidsMoyenInitial,
        if (fournisseur.isNotEmpty) 'fournisseur': fournisseur,
        'cout_achat_fcfa': coutAchatFcfa,
      },
    );
    _changed();
    return LotModel.fromJson(unwrap<Map<String, dynamic>>(json));
  }

  @override
  Stream<List<LotModel>> get getLotsStream {
    return pollingStream(
      client: client,
      resources: {ApiResources.lots},
      fetch: () async {
        final json = await client.get('/lots');
        return unwrap<List<dynamic>>(json)
            .map((l) => LotModel.fromJson(l as Map<String, dynamic>))
            .toList();
      },
    );
  }

  @override
  Future<LotModel> showLot({required String id}) async => LotModel.fromJson(
    unwrap<Map<String, dynamic>>(await client.get('/lots/$id')),
  );

  @override
  Future<List<FiliereEntity>> getFilieres() async {
    final json = await client.get('/filieres');
    return unwrap<List<dynamic>>(json)
        .map((f) => f as Map<String, dynamic>)
        .map(
          (f) => FiliereEntity(
            id: f['id'].toString(),
            nom: f['nom'] as String,
            especes: (f['especes'] as List<dynamic>)
                .map((e) => (e as Map<String, dynamic>)['nom'] as String)
                .toList(),
          ),
        )
        .toList();
  }

  @override
  Future<void> deleteLot({required String id}) async {
    await client.delete('/lots/$id');
    client.notifyChanged(ApiResources.lots);
  }

  @override
  Future<void> closeLot({
    required String id,
    required int effectifFinal,
    String? affectationId,
  }) async {
    await client.post(
      '/lots/$id/close',
      body: {
        'effectif_final': effectifFinal,
        if (affectationId != null) 'affectation_id': int.parse(affectationId),
      },
    );
    _changed();
  }

  @override
  Future<void> ajusterEffectif({
    required String id,
    required int effectif,
    String? motif,
  }) async {
    await client.post(
      '/lots/$id/effectif',
      body: {
        'effectif': effectif,
        if (motif != null && motif.trim().isNotEmpty) 'motif': motif.trim(),
      },
    );
    _changed();
  }

  @override
  Future<void> calibrerLot({
    required String lotOrigineId,
    required List<CalibrageRepartition> repartitions,
    int? effectifResteCompte,
    String? affectationId,
  }) async {
    await client.post(
      '/lots/$lotOrigineId/calibrate',
      body: {
        if (affectationId != null) 'affectation_id': int.parse(affectationId),
        'repartitions': [
          for (final r in repartitions)
            {
              'emplacement_id': r.emplacementId,
              'effectif': r.effectif,
              if (r.codeSuffixe.isNotEmpty) 'code_suffixe': r.codeSuffixe,
            },
        ],
        'effectif_reste_compte': ?effectifResteCompte,
      },
    );
    _changed();
  }

  @override
  Future<void> trierLot({
    required String lotId,
    required String affectationId,
    required List<CalibrageRepartition> repartitions,
  }) async {
    await client.post(
      '/lots/$lotId/tri',
      body: {
        'affectation_id': int.parse(affectationId),
        'repartitions': [
          for (final r in repartitions)
            {'emplacement_id': r.emplacementId, 'effectif': r.effectif},
        ],
      },
    );
    _changed();
  }

  @override
  Future<void> affecter({
    required String lotId,
    required String emplacementId,
    required int effectif,
  }) async {
    await client.post(
      '/lots/$lotId/affecter',
      body: {'emplacement_id': int.parse(emplacementId), 'effectif': effectif},
    );
    _changed();
  }
}
