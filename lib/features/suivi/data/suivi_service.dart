import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/error/exceptions.dart';
import '../../../core/network/api_client.dart';
import 'suivi_models.dart';

class SuiviService {
  SuiviService(this._client);

  static const _cle = 'suivi_en_attente';

  final ApiClient _client;
  final _changes = StreamController<List<SaisieEnAttente>>.broadcast();
  List<SaisieEnAttente>? _cache;
  bool _flushEnCours = false;

  Future<List<CycleActif>> cycles() async {
    final json = await _client.get('/cycles-actifs') as Map<String, dynamic>;
    return [
      for (final c in json['data'] as List<dynamic>)
        ...CycleActif.parBacs(c as Map<String, dynamic>),
    ];
  }

  Future<List<PeseeHistorique>> pesees(String lotId) async {
    final json =
        await _client.get('/lots/$lotId/pesees') as Map<String, dynamic>;
    return (json['data'] as List<dynamic>)
        .map((p) => PeseeHistorique.fromJson(p as Map<String, dynamic>))
        .toList();
  }

  Future<RationConseillee> rationConseillee(
    String lotId, {
    String? affectationId,
  }) async {
    final json = await _client.get(
      '/lots/$lotId/ration-conseillee',
      query: {'affectation_id': ?affectationId},
    ) as Map<String, dynamic>;
    return RationConseillee.fromJson(json);
  }

  Future<void> appliquerRation({
    required String lotId,
    required String produitId,
    int? grammesJour,
    String? affectationId,
  }) async {
    // Sans « grammes_jour », c'est la ration conseillée ; avec, celle du patron, gardée après les pesées.
    await _client.post(
      '/lots/$lotId/ration-conseillee/appliquer',
      body: {
        'produit_id': int.parse(produitId),
        'grammes_jour': ?grammesJour,
        if (affectationId != null) 'affectation_id': int.parse(affectationId),
      },
    );
  }

  Future<ResultatEnvoi> enregistrerMorts({
    required CycleActif cycle,
    required int nombre,
    required DateTime date,
    String? motif,
  }) {
    final jour = date.toLocal();
    return _envoyer(
      SaisieEnAttente(
        reference: _reference(),
        type: TypeSaisie.mortalite,
        lotId: cycle.id,
        lotCode: cycle.code,
        corps: {
          if (cycle.affectationId != null)
            'affectation_id': int.parse(cycle.affectationId!),
          'nombre': nombre,
          'date':
              '${jour.year.toString().padLeft(4, '0')}-${jour.month.toString().padLeft(2, '0')}-${jour.day.toString().padLeft(2, '0')}',
          if (motif != null && motif.trim().isNotEmpty) 'motif': motif.trim(),
        },
        creeLe: DateTime.now(),
      ),
    );
  }

  Future<ResultatEnvoi> enregistrerPesee({
    required CycleActif cycle,
    required double poidsTotalKg,
    required int nombrePesees,
    DateTime? date,
    String? note,
  }) {
    final maintenant = DateTime.now();
    return _envoyer(
      SaisieEnAttente(
        reference: _reference(),
        type: TypeSaisie.pesee,
        lotId: cycle.id,
        lotCode: cycle.code,
        corps: {
          if (cycle.affectationId != null)
            'affectation_id': int.parse(cycle.affectationId!),
          'poids_total_kg': poidsTotalKg,
          'nombre_pesees': nombrePesees,
          'date_pesee': (date ?? maintenant).toUtc().toIso8601String(),
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        },
        creeLe: maintenant,
      ),
    );
  }

  Future<ResultatEnvoi> enregistrerTemperature({
    required CycleActif cycle,
    required double temperatureC,
  }) {
    final maintenant = DateTime.now();
    return _envoyer(
      SaisieEnAttente(
        reference: _reference(),
        type: TypeSaisie.temperature,
        lotId: cycle.id,
        lotCode: cycle.code,
        corps: {
          'temperature_c': temperatureC,
          'date_releve': maintenant.toUtc().toIso8601String(),
        },
        creeLe: maintenant,
      ),
    );
  }

  Future<ResultatEnvoi> _envoyer(SaisieEnAttente saisie) async {
    try {
      await _poster(saisie);
      return ResultatEnvoi.envoye;
    } on NetworkException {
      await _ajouter(saisie);
      return ResultatEnvoi.enAttente;
    }
  }

  Future<void> _poster(SaisieEnAttente saisie) => _client.post(
    saisie.chemin,
    body: {...saisie.corps, 'reference': saisie.reference},
  );

  Future<int> envoyerEnAttente() async {
    if (_flushEnCours) return (await toutes()).length;
    _flushEnCours = true;
    try {
      for (final saisie in [...await toutes()]) {
        try {
          await _poster(saisie);
          await _retirer(saisie.reference);
        } on NetworkException {
          break;
        } on AuthException {
          break;
        } on ServerException catch (e) {
          if (e is NotFoundException ||
              e is PermissionException ||
              e is ValidationException) {
            await _retirer(saisie.reference);
          }
        }
      }
      return (await toutes()).length;
    } finally {
      _flushEnCours = false;
    }
  }

  Future<List<SaisieEnAttente>> toutes() async {
    if (_cache != null) return _cache!;
    final prefs = await SharedPreferences.getInstance();
    final brut = prefs.getString(_cle);
    _cache = brut == null
        ? []
        : (jsonDecode(brut) as List<dynamic>)
              .map((s) => SaisieEnAttente.fromJson(s as Map<String, dynamic>))
              .toList();
    return _cache!;
  }

  Stream<List<SaisieEnAttente>> surveiller() async* {
    yield await toutes();
    yield* _changes.stream;
  }

  Future<void> _ajouter(SaisieEnAttente saisie) async =>
      _sauver([...await toutes(), saisie]);

  Future<void> _retirer(String reference) async => _sauver(
    [...await toutes()]..removeWhere((s) => s.reference == reference),
  );

  Future<void> _sauver(List<SaisieEnAttente> liste) async {
    _cache = liste;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _cle,
      jsonEncode(liste.map((s) => s.toJson()).toList()),
    );
    _changes.add(liste);
  }

  String _reference() {
    final hasard = Random.secure();
    final alea = List.generate(
      8,
      (_) => hasard.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    return '${DateTime.now().microsecondsSinceEpoch.toRadixString(16)}-$alea';
  }
}
