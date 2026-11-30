import '../../../core/network/api_client.dart';

typedef Json = Map<String, dynamic>;

List<Json> _liste(dynamic json) =>
    unwrap<List<dynamic>>(json).cast<Json>().toList();

/// Tout ce que le patron fait depuis le mobile en plus des écrans historiques : journal du jour, fiche d'un bac,
/// repas par emplacement et paramètres. Chaque méthode correspond à une route de l'API.
class PatronService {
  PatronService(this._client);

  final ApiClient _client;

  // --- Journal du jour et fiche d'un bac
  Future<Json> journal(DateTime jour) async =>
      await _client.get('/journal', query: {'date': _date(jour)}) as Json;

  Future<Json> ficheBac(String emplacementId) async =>
      await _client.get('/locations/$emplacementId/fiche') as Json;

  // --- Ventes au kilo
  Future<Json> ventes({String? paiement, String? cycleId}) async =>
      unwrap<Json>(
        await _client.get(
          '/ventes',
          query: {'paiement': ?paiement, 'cycle_id': ?cycleId},
        ),
      );

  Future<List<Json>> bacsVendables() async =>
      _liste(await _client.get('/ventes/bacs'));

  Future<void> vendre({
    required String affectationId,
    required int nombrePoissons,
    double? poidsKg,
    double? prixKg,
    String? client,
    double? montantPaye,
    bool recolteComplete = false,
  }) async => _client.post(
    '/ventes',
    body: {
      'affectation_id': int.parse(affectationId),
      'nombre_poissons': nombrePoissons,
      'poids_kg': ?poidsKg,
      'prix_kg': ?prixKg,
      if (client != null && client.trim().isNotEmpty) 'client': client.trim(),
      'montant_paye': ?montantPaye,
      'recolte_complete': recolteComplete,
    },
  );

  Future<void> corrigerVente(
    String id, {
    required double poidsKg,
    required double prixKg,
    String? client,
  }) async => _client.patch(
    '/ventes/$id',
    body: {
      'poids_kg': poidsKg,
      'prix_kg': prixKg,
      'client': client?.trim() ?? '',
    },
  );

  Future<void> encaisser(String id, double montant) async =>
      _client.post('/ventes/$id/paiements', body: {'montant': montant});

  Future<void> annulerVente(String id, String motif) async =>
      _client.post('/ventes/$id/annuler', body: {'motif': motif.trim()});

  // --- Historique d'un cycle ou d'un bac
  Future<Json> historiqueCycle(String lotId) async =>
      unwrap<Json>(await _client.get('/lots/$lotId/historique'));

  Future<Json> historiqueBac(String emplacementId) async =>
      unwrap<Json>(await _client.get('/locations/$emplacementId/historique'));

  // --- Repas par emplacement
  Future<List<Json>> rations() async => _liste(await _client.get('/rations'));

  Future<void> enregistrerRation({
    String? id,
    required String emplacementId,
    required String produitId,
    required List<({String heure, int part})> repas,
    required List<String> agentIds,
    double? rationPatronKg,
  }) async {
    final corps = {
      'emplacement_id': int.parse(emplacementId),
      'produit_id': int.parse(produitId),
      'repas': [
        for (final r in repas) {'heure': r.heure, 'part': r.part},
      ],
      'agent_ids': agentIds.map(int.parse).toList(),
      'ration_patron_kg': ?rationPatronKg,
    };
    if (id == null) {
      await _client.post('/rations', body: corps);
    } else {
      await _client.put('/rations/$id', body: corps);
    }
  }

  Future<void> basculerRation(String id) async =>
      _client.post('/rations/$id/actif');

  Future<void> recalculerRation(String id) async =>
      _client.post('/rations/$id/recalculer');

  Future<void> supprimerRation(String id) async =>
      _client.delete('/rations/$id');

  // --- Listes utiles aux formulaires
  Future<List<Json>> emplacements() async =>
      _liste(await _client.get('/locations'));

  Future<List<Json>> aliments() async =>
      _liste(await _client.get('/stocks-produits'))
          .where((p) => p['categorie'] == 'aliments')
          .toList();

  Future<List<Json>> agents() async => _liste(await _client.get('/users'))
      .where((u) => u['role'] == 'agent' && u['actif'] != false)
      .toList();

  // --- Réglages
  Future<Json> reglages() async => await _client.get('/reglages') as Json;

  Future<void> enregistrerReglages(Json valeurs) async =>
      _client.put('/reglages', body: valeurs);

  // --- Types d'activité
  Future<List<Json>> typesActivite() async =>
      _liste(await _client.get('/activity-types'));

  Future<void> creerTypeActivite(String nom) async =>
      _client.post('/activity-types', body: {'nom': nom.trim()});

  Future<void> modifierTypeActivite(String id, Json valeurs) async =>
      _client.patch('/activity-types/$id', body: valeurs);

  Future<void> supprimerTypeActivite(String id) async =>
      _client.delete('/activity-types/$id');

  // --- Filières et espèces
  Future<List<Json>> filieres() async => _liste(await _client.get('/filieres'));

  Future<void> creerFiliere(String nom) async =>
      _client.post('/filieres', body: {'nom': nom.trim()});

  Future<void> renommerFiliere(String id, String nom) async =>
      _client.patch('/filieres/$id', body: {'nom': nom.trim()});

  Future<void> supprimerFiliere(String id) async =>
      _client.delete('/filieres/$id');

  Future<void> ajouterEspece(String filiereId, String nom) async => _client
      .post('/filieres/$filiereId/especes', body: {'nom': nom.trim()});

  Future<void> renommerEspece(String id, String nom) async =>
      _client.patch('/especes/$id', body: {'nom': nom.trim()});

  Future<void> supprimerEspece(String id) async =>
      _client.delete('/especes/$id');

  // --- Types d'emplacement
  Future<List<Json>> typesEmplacement() async =>
      _liste(await _client.get('/location-types'));

  Future<void> creerTypeEmplacement(String nom, String mesure) async =>
      _client.post(
        '/location-types',
        body: {'nom': nom.trim(), 'mesure': mesure},
      );

  Future<void> modifierTypeEmplacement(
    String id,
    String nom,
    String mesure,
  ) async => _client.patch(
    '/location-types/$id',
    body: {'nom': nom.trim(), 'mesure': mesure},
  );

  Future<void> supprimerTypeEmplacement(String id) async =>
      _client.delete('/location-types/$id');

  static String _date(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
