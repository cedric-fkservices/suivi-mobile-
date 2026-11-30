import 'dart:convert';
import 'dart:io';

import 'package:aqua_gestion/core/error/exceptions.dart';
import 'package:aqua_gestion/core/network/api_client.dart';
import 'package:aqua_gestion/core/network/polling_stream.dart';
import 'package:aqua_gestion/core/utils/result.dart';
import 'package:aqua_gestion/features/activities/data/datasources/activity_remote_data_source.dart';
import 'package:aqua_gestion/features/activities/data/datasources/proof_queue.dart';
import 'package:aqua_gestion/features/activities/data/models/activity_model.dart';
import 'package:aqua_gestion/features/activities/data/repositories/activity_repository_impl.dart';
import 'package:aqua_gestion/features/activities/domain/entities/activity_entity.dart';
import 'package:aqua_gestion/features/activities/domain/repositories/activity_repository.dart';
import 'package:aqua_gestion/features/lots/data/datasources/lot_remote_data_source.dart';
import 'package:aqua_gestion/features/lots/domain/entities/calibrage_repartition.dart';
import 'package:aqua_gestion/features/patron/data/patron_service.dart';
import 'package:aqua_gestion/features/stocks/data/datasources/stock_remote_data_source.dart';
import 'package:aqua_gestion/features/stocks/domain/entities/stock_produit_entity.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> activiteJson({
  String id = '1',
  String status = 'planifiee',
  String heurePrevue = '2026-11-04T07:00:00+00:00',
  String? motifRefus,
  String? preuveValideeLe,
}) => {
  'id': id,
  'type': 'Nourrissage',
  'titre': 'Nourrir Bac $id',
  'instructions': null,
  'lot': 'A-016',
  'lotId': '3',
  'emplacement': 'Bac 3',
  'emplacementId': '5',
  'heurePrevue': heurePrevue,
  'status': status,
  'agentId': '7',
  'agentNom': 'Koffi',
  'creeParUid': '1',
  'dateCreation': '2026-11-01T10:00:00+00:00',
  'photoPreuveObligatoire': true,
  'repetitionActive': false,
  'preuvePhotoUrl': null,
  'commentaireAgent': null,
  'dateRealisation': null,
  'preuveValideeLe': preuveValideeLe,
  'motifRefus': motifRefus,
  'nbRefus': motifRefus == null ? 0 : 1,
};

ApiClient clientAvec(MockClient http) => ApiClient(
  baseUrl: 'http://test/api',
  httpClient: http,
  storage: const FlutterSecureStorage(),
);

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({'api_token': 'jeton'});
    SharedPreferences.setMockInitialValues({});
  });

  group('ActivityModel.fromJson', () {
    test("lit les heures « à l'horloge » et les nouveaux champs", () {
      final a = ActivityModel.fromJson(
        activiteJson(status: 'enCours', motifRefus: 'Mauvais bac'),
      );

      expect(a.heurePrevue.hour, 7);
      expect(a.heurePrevue.isUtc, isFalse);
      expect(a.status, ActivityStatus.enCours);
      expect(a.lotId, '3');
      expect(a.instructions, '');
      expect(a.motifRefus, 'Mauvais bac');
      expect(a.nbRefus, 1);
      expect(a.lieu, 'A-016 · Bac 3');
    });

    test(
      'statuts : annulée jamais en retard, à refaire, preuve à vérifier',
      () {
        final passe = DateTime.now()
            .subtract(const Duration(days: 1))
            .toIso8601String();

        expect(
          ActivityModel.fromJson(activiteJson(heurePrevue: passe)).estEnRetard,
          isTrue,
        );
        expect(
          ActivityModel.fromJson(
            activiteJson(heurePrevue: passe, status: 'annulee'),
          ).estEnRetard,
          isFalse,
        );
        expect(
          ActivityModel.fromJson(activiteJson(motifRefus: 'x')).estARefaire,
          isTrue,
        );
        expect(
          ActivityModel.fromJson(activiteJson(status: 'realisee'))
              .preuveAVerifier,
          isTrue,
        );
        expect(
          ActivityModel.fromJson(
            activiteJson(
              status: 'realisee',
              preuveValideeLe: '2026-11-04T08:00:00+00:00',
            ),
          ).preuveAVerifier,
          isFalse,
        );
      },
    );
  });

  group('ApiClient', () {
    test('envoie le jeton et lit la réponse', () async {
      late http.BaseRequest recue;
      final client = clientAvec(
        MockClient((request) async {
          recue = request;
          return http.Response(jsonEncode({'data': []}), 200);
        }),
      );

      expect(unwrap<List<dynamic>>(await client.get('/activities')), isEmpty);
      expect(recue.headers['Authorization'], 'Bearer jeton');
      expect(recue.url.toString(), 'http://test/api/activities');
    });

    test('422 : premier message de validation du serveur', () async {
      final client = clientAvec(
        MockClient(
          (_) async => http.Response(
            jsonEncode({
              'message': 'Données invalides',
              'errors': {
                'motif': ["Expliquez à l'agent ce qui ne va pas."],
              },
            }),
            422,
          ),
        ),
      );

      await expectLater(
        client.post('/activities/1/reject-proof'),
        throwsA(
          isA<ValidationException>().having(
            (e) => e.message,
            'message',
            "Expliquez à l'agent ce qui ne va pas.",
          ),
        ),
      );
    });

    test('401 : session fermée et signalée', () async {
      final client = clientAvec(
        MockClient(
          (_) async => http.Response('{"message":"Unauthenticated."}', 401),
        ),
      );
      final signal = client.unauthorized.first;

      await expectLater(client.get('/me'), throwsA(isA<AuthException>()));
      await signal;
      expect(await client.token, isNull);
    });

    test('pas de réseau : NetworkException', () async {
      final client = clientAvec(
        MockClient((_) async => throw const SocketException('hors ligne')),
      );

      await expectLater(client.get('/lots'), throwsA(isA<NetworkException>()));
    });
  });

  test(
    "pollingStream recharge après une modification faite dans l'app",
    () async {
      var appels = 0;
      final client = clientAvec(
        MockClient((_) async => http.Response('{}', 200)),
      );
      final valeurs = <int>[];
      final sub = pollingStream<int>(
        client: client,
        resources: {ApiResources.activities},
        interval: const Duration(hours: 1),
        fetch: () async => ++appels,
      ).listen(valeurs.add);

      await pumpEventQueue();
      client.notifyChanged(ApiResources.lots);
      client.notifyChanged(ApiResources.activities);
      await pumpEventQueue();

      expect(valeurs, [1, 2]);
      await sub.cancel();
    },
  );

  group('preuve hors ligne', () {
    test(
      "mise en file, affichée réalisée, puis envoyée au retour du réseau",
      () async {
        var reseau = false;
        var preuvesRecues = 0;
        final client = clientAvec(
          MockClient((request) async {
            if (!reseau) throw const SocketException('hors ligne');
            if (request.url.path.endsWith('/submit-proof')) {
              preuvesRecues++;
              return http.Response(jsonEncode({'data': activiteJson()}), 200);
            }
            return http.Response(
              jsonEncode({
                'data': [activiteJson()],
              }),
              200,
            );
          }),
        );
        final repository = ActivityRepositoryImpl(
          remoteDataSource: ActivityRemoteDataSourceImpl(client: client),
          proofQueue: ProofQueue(),
        );

        final resultat = await repository.submitProof(
          id: '1',
          titre: 'Nourrir Bac 1',
          photo: [1, 2, 3],
        );
        expect(resultat.dataOrNull, ProofSubmission.enAttente);
        expect(
          (await repository.pendingProofsStream.first).single.titre,
          'Nourrir Bac 1',
        );

        reseau = true;
        final listes = <List<ActivityEntity>>[];
        final sub = repository.getActivitiesStream.listen(listes.add);
        await pumpEventQueue(times: 50);

        expect(preuvesRecues, 1);
        expect(await repository.flushPendingProofs(), 0);
        expect(listes, isNotEmpty);
        await sub.cancel();
      },
    );

    test('une preuve refusée définitivement (403) quitte la file', () async {
      final client = clientAvec(
        MockClient(
          (_) async => http.Response(
            '{"message":"Cette action est non autorisée."}',
            403,
          ),
        ),
      );
      final queue = ProofQueue();
      await queue.add(
        PendingProof(
          activityId: '9',
          titre: 'Annulée',
          realiseeLe: DateTime(2026, 11, 4),
        ),
      );
      final repository = ActivityRepositoryImpl(
        remoteDataSource: ActivityRemoteDataSourceImpl(client: client),
        proofQueue: queue,
      );

      expect(await repository.flushPendingProofs(), 0);
    });
  });

  test('planning : activités créées et répétitions à venir', () async {
    final client = clientAvec(
      MockClient(
        (request) async => http.Response(
          jsonEncode({
            'lundi': '2026-11-02',
            'entrees': [
              {
                'agentId': '7',
                'agentNom': 'Koffi',
                'heurePrevue': '2026-11-04T16:00:00+00:00',
                'titre': 'Nourrir Bac 1',
                'lieu': 'A-016',
                'prevue': false,
                'templateId': null,
                'activite': activiteJson(),
              },
              {
                'agentId': '7',
                'agentNom': 'Koffi',
                'heurePrevue': '2026-11-05T06:00:00+00:00',
                'titre': 'Contrôle',
                'lieu': null,
                'prevue': true,
                'templateId': '2',
                'activite': null,
              },
            ],
          }),
          200,
        ),
      ),
    );

    final planning = await ActivityRemoteDataSourceImpl(client: client)
        .planningStream(DateTime(2026, 11, 6))
        .first;

    expect(planning.lundi, DateTime(2026, 11, 2));
    expect(planning.entrees.first.activite?.id, '1');
    expect(planning.entrees.last.prevue, isTrue);
    expect(planning.entrees.last.activite, isNull);
    expect(planning.entrees.last.heurePrevue.hour, 6);
  });

  test('lot : suppression envoyée au serveur, refus expliqué', () async {
    final requetes = <String>[];
    final client = clientAvec(
      MockClient((request) async {
        requetes.add('${request.method} ${request.url.path}');
        return request.url.path.endsWith('/9')
            ? http.Response(
                jsonEncode({
                  'message': 'clôturez-le',
                  'errors': {
                    'lot': ['Ce lot a déjà des activités : clôturez-le.'],
                  },
                }),
                422,
              )
            : http.Response('', 204);
      }),
    );
    final source = LotRemoteDataSourceImpl(client: client);

    await source.deleteLot(id: '3');
    await expectLater(
      source.deleteLot(id: '9'),
      throwsA(isA<ValidationException>()),
    );
    expect(requetes, ['DELETE /api/lots/3', 'DELETE /api/lots/9']);
  });

  test('tri et vente : routes et corps envoyés au serveur', () async {
    final envois = <String>[];
    final client = clientAvec(
      MockClient((request) async {
        envois.add('${request.method} ${request.url.path} ${request.body}');
        return http.Response(jsonEncode({'data': {}}), 200);
      }),
    );

    await LotRemoteDataSourceImpl(client: client).trierLot(
      lotId: '4',
      affectationId: '7',
      repartitions: const [
        CalibrageRepartition(emplacementId: '2', effectif: 150, codeSuffixe: ''),
      ],
    );
    await PatronService(client).vendre(
      affectationId: '7',
      nombrePoissons: 100,
      poidsKg: 50,
      prixKg: 1500,
      montantPaye: 25000,
    );
    await PatronService(client).encaisser('9', 50000);

    expect(envois[0], startsWith('POST /api/lots/4/tri '));
    expect(jsonDecode(envois[0].split(' ').skip(2).join(' ')), {
      'affectation_id': 7,
      'repartitions': [
        {'emplacement_id': '2', 'effectif': 150},
      ],
    });
    expect(envois[1], startsWith('POST /api/ventes '));
    expect(envois[1], contains('"montant_paye":25000'));
    expect(envois[2], startsWith('POST /api/ventes/9/paiements '));
  });

  test(
    'stock de départ envoyé avec le produit, en une seule requête',
    () async {
      final corps = <Map<String, dynamic>>[];
      final client = clientAvec(
        MockClient((request) async {
          corps.add(jsonDecode(request.body) as Map<String, dynamic>);
          return http.Response(
            jsonEncode({
              'data': {'id': 4, 'nom': 'Granulés', 'quantiteActuelle': 12},
            }),
            201,
          );
        }),
      );

      final produit = await StockRemoteDataSourceImpl(client: client)
          .createProduit(
            nom: 'Granulés',
            categorie: CategorieProduit.aliments,
            quantiteActuelle: 12,
            unite: 'sac',
            seuilAlerte: 5,
            fournisseur: '',
            prixMoyenUnitaire: 0,
          );

      expect(corps, hasLength(1));
      expect(corps.single['quantite_initiale'], 12);
      expect(produit.quantiteActuelle, 12);
    },
  );

  test('Result.when', () {
    expect(const Success(3).when(success: (v) => v, failure: (_) => 0), 3);
  });
}
