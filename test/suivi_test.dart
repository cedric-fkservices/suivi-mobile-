import 'dart:convert';
import 'dart:io';

import 'package:aqua_gestion/core/error/exceptions.dart';
import 'package:aqua_gestion/core/network/api_client.dart';
import 'package:aqua_gestion/features/suivi/data/suivi_models.dart';
import 'package:aqua_gestion/features/suivi/data/suivi_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const cycle = CycleActif(
  id: '4',
  code: 'A-016',
  espece: 'Clarias (silure)',
  emplacementNom: 'Bac 3',
  effectifActuel: 1000,
  poidsMoyenG: 50,
);

SuiviService serviceAvec(MockClient mock) => SuiviService(
  ApiClient(
    baseUrl: 'http://test/api',
    httpClient: mock,
    storage: const FlutterSecureStorage(),
  ),
);

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({'api_token': 'jeton'});
    SharedPreferences.setMockInitialValues({});
  });

  test('une pesée en ligne est envoyée avec sa référence et sa date', () async {
    final corps = <Map<String, dynamic>>[];
    final service = serviceAvec(
      MockClient((request) async {
        expect(request.url.path, '/api/lots/4/pesees');
        corps.add(jsonDecode(request.body) as Map<String, dynamic>);
        return http.Response('{"id":"1","poidsMoyenG":50}', 201);
      }),
    );

    final resultat = await service.enregistrerPesee(
      cycle: cycle,
      poidsTotalKg: 1.5,
      nombrePesees: 30,
    );

    expect(resultat, ResultatEnvoi.envoye);
    expect(corps.single['poids_total_kg'], 1.5);
    expect(corps.single['nombre_pesees'], 30);
    expect(corps.single['reference'], isNotEmpty);
    expect(corps.single['date_pesee'], endsWith('Z'));
    expect(await service.toutes(), isEmpty);
  });

  test(
    'hors ligne, la saisie est gardée puis renvoyée une seule fois',
    () async {
      var enLigne = false;
      final recus = <Map<String, dynamic>>[];
      final service = serviceAvec(
        MockClient((request) async {
          if (!enLigne) throw const SocketException('hors ligne');
          recus.add(jsonDecode(request.body) as Map<String, dynamic>);
          return http.Response('{"id":"1","effectifActuel":990}', 201);
        }),
      );

      final resultat = await service.enregistrerMorts(
        cycle: cycle,
        nombre: 10,
        date: DateTime(2026, 11, 8),
        motif: ' manque d oxygène ',
      );

      expect(resultat, ResultatEnvoi.enAttente);
      final file = await service.toutes();
      expect(file, hasLength(1));
      expect(file.single.lotCode, 'A-016');

      expect(await service.envoyerEnAttente(), 1);

      enLigne = true;
      expect(await service.envoyerEnAttente(), 0);
      expect(await service.envoyerEnAttente(), 0);

      expect(recus, hasLength(1));
      expect(recus.single['nombre'], 10);
      expect(recus.single['date'], '2026-11-08');
      expect(recus.single['motif'], 'manque d oxygène');
      expect(recus.single['reference'], file.single.reference);
    },
  );

  test('la file survit au redémarrage de l\'application', () async {
    final hors = serviceAvec(
      MockClient((_) async => throw const SocketException('hors ligne')),
    );
    await hors.enregistrerMorts(cycle: cycle, nombre: 3, date: DateTime.now());

    final apres = serviceAvec(
      MockClient((_) async => http.Response('{}', 201)),
    );

    expect(await apres.toutes(), hasLength(1));
  });

  test(
    'une saisie refusée par le serveur n\'est pas mise en attente',
    () async {
      final service = serviceAvec(
        MockClient(
          (_) async => http.Response(
            '{"message":"Il ne reste que 5 poissons.","errors":{"nombre":["Il ne reste que 5 poissons."]}}',
            422,
          ),
        ),
      );

      await expectLater(
        service.enregistrerMorts(
          cycle: cycle,
          nombre: 99,
          date: DateTime.now(),
        ),
        throwsA(isA<ValidationException>()),
      );
      expect(await service.toutes(), isEmpty);
    },
  );

  test('une saisie devenue invalide est abandonnée au renvoi', () async {
    var enLigne = false;
    final service = serviceAvec(
      MockClient((request) async {
        if (!enLigne) throw const SocketException('hors ligne');
        return http.Response('{"message":"Cycle clôturé."}', 422);
      }),
    );
    await service.enregistrerMorts(
      cycle: cycle,
      nombre: 2,
      date: DateTime.now(),
    );

    enLigne = true;

    expect(await service.envoyerEnAttente(), 0);
  });

  test(
    'un relevé de température hors ligne est renvoyé avec sa date',
    () async {
      var enLigne = false;
      final recus = <Map<String, dynamic>>[];
      final service = serviceAvec(
        MockClient((request) async {
          if (!enLigne) throw const SocketException('hors ligne');
          expect(request.url.path, '/api/lots/4/temperatures');
          recus.add(jsonDecode(request.body) as Map<String, dynamic>);
          return http.Response('{"id":"1","temperatureC":27.5}', 201);
        }),
      );

      final resultat = await service.enregistrerTemperature(
        cycle: cycle,
        temperatureC: 27.5,
      );

      expect(resultat, ResultatEnvoi.enAttente);
      expect((await service.toutes()).single.resume, 'Eau à 27.5 °C');

      enLigne = true;

      expect(await service.envoyerEnAttente(), 0);
      expect(recus.single['temperature_c'], 27.5);
      expect(recus.single['date_releve'], endsWith('Z'));
      expect(recus.single['reference'], isNotEmpty);
    },
  );

  test('la ration conseillée est lue depuis le serveur', () async {
    final service = serviceAvec(
      MockClient(
        (_) async => http.Response(
          jsonEncode({
            'poidsMoyenG': 50,
            'source': 'pesee',
            'dernierePeseeLe': null,
            'joursDepuisPesee': 2,
            'peseePerimee': false,
            'effectif': 800,
            'biomasseKg': 40,
            'tauxPourcent': 5.5,
            'rationJourG': 2200,
            'rationMatinG': 1100,
            'rationSoirG': 1100,
            'message': null,
            'temperatureRequise': true,
            'temperatureC': 30,
            'joursDepuisReleve': 0,
            'avertissements': ['Eau à 34 °C, hors tableau.'],
          }),
          200,
        ),
      ),
    );

    final ration = await service.rationConseillee('4');

    expect(ration.disponible, isTrue);
    expect(ration.rationJourG, 2200);
    expect(ration.peseePerimee, isFalse);
    expect(ration.temperatureRequise, isTrue);
    expect(ration.temperatureC, 30);
    expect(ration.avertissements, ['Eau à 34 °C, hors tableau.']);
  });
}
