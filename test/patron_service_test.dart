import 'dart:convert';

import 'package:aqua_gestion/core/network/api_client.dart';
import 'package:aqua_gestion/features/patron/data/patron_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

PatronService serviceAvec(MockClient mock) => PatronService(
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

  test('le journal demande le jour choisi', () async {
    late http.Request vue;
    final service = serviceAvec(
      MockClient((request) async {
        vue = request;
        return http.Response(jsonEncode({'lignes': [], 'saisies': {}}), 200);
      }),
    );

    await service.journal(DateTime(2026, 11, 5));

    expect(vue.url.path, '/api/journal');
    expect(vue.url.queryParameters['date'], '2026-11-05');
  });

  test('une nouvelle ration part en POST avec ses repas et ses agents', () async {
    late http.Request vue;
    final service = serviceAvec(
      MockClient((request) async {
        vue = request;
        return http.Response('{}', 201);
      }),
    );

    await service.enregistrerRation(
      emplacementId: '4',
      produitId: '9',
      repas: [(heure: '07:00', part: 60), (heure: '16:00', part: 40)],
      agentIds: ['7', '8'],
      rationPatronKg: 12.5,
    );

    expect(vue.method, 'POST');
    expect(vue.url.path, '/api/rations');
    final corps = jsonDecode(vue.body) as Map<String, dynamic>;
    expect(corps['emplacement_id'], 4);
    expect(corps['produit_id'], 9);
    expect(corps['agent_ids'], [7, 8]);
    expect(corps['ration_patron_kg'], 12.5);
    expect(corps['repas'], [
      {'heure': '07:00', 'part': 60},
      {'heure': '16:00', 'part': 40},
    ]);
  });

  test('modifier une ration part en PUT sur sa route', () async {
    late http.Request vue;
    final service = serviceAvec(
      MockClient((request) async {
        vue = request;
        return http.Response('{}', 200);
      }),
    );

    await service.enregistrerRation(
      id: '12',
      emplacementId: '4',
      produitId: '9',
      repas: [(heure: '08:00', part: 100)],
      agentIds: [],
    );

    expect(vue.method, 'PUT');
    expect(vue.url.path, '/api/rations/12');
    expect((jsonDecode(vue.body) as Map).containsKey('ration_patron_kg'), isFalse);
  });

  test('un type d\'activité change un seul réglage à la fois', () async {
    late http.Request vue;
    final service = serviceAvec(
      MockClient((request) async {
        vue = request;
        return http.Response('{}', 200);
      }),
    );

    await service.modifierTypeActivite('3', {'releveMorts': true});

    expect(vue.method, 'PATCH');
    expect(vue.url.path, '/api/activity-types/3');
    expect(jsonDecode(vue.body), {'releveMorts': true});
  });

  test('les aliments et les agents sont filtrés côté application', () async {
    final service = serviceAvec(
      MockClient((request) async {
        if (request.url.path.endsWith('/stocks-produits')) {
          return http.Response(
            jsonEncode({
              'data': [
                {'id': '1', 'nom': 'Granulé', 'categorie': 'aliments'},
                {'id': '2', 'nom': 'Sel', 'categorie': 'produits'},
              ],
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'data': [
              {'uid': '1', 'nom': 'Patron', 'role': 'patron', 'actif': true},
              {'uid': '2', 'nom': 'Koffi', 'role': 'agent', 'actif': true},
              {'uid': '3', 'nom': 'Parti', 'role': 'agent', 'actif': false},
            ],
          }),
          200,
        );
      }),
    );

    expect((await service.aliments()).map((a) => a['nom']), ['Granulé']);
    expect((await service.agents()).map((a) => a['nom']), ['Koffi']);
  });
}
