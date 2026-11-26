import '../../../core/network/api_client.dart';
import '../../../core/utils/date_heure.dart';
import 'rappel_models.dart';

class RappelService {
  RappelService(this._client);

  final ApiClient _client;

  Future<List<RappelEntity>> lister() async {
    final json = await _client.get('/rappels');
    return unwrap<List<dynamic>>(json)
        .map((r) => RappelEntity.fromJson(r as Map<String, dynamic>))
        .toList();
  }

  Map<String, dynamic> _corps({
    required String titre,
    required String message,
    required DateTime dateHeure,
    required int avanceMinutes,
    required List<String> emplacementIds,
  }) => {
    'titre': titre.trim(),
    'message': message.trim().isEmpty ? null : message.trim(),
    'date_heure': dateHeureLocale(dateHeure),
    'avance_minutes': avanceMinutes,
    'emplacement_ids': emplacementIds.map(int.parse).toList(),
  };

  Future<void> creer({
    required String titre,
    required String message,
    required DateTime dateHeure,
    required int avanceMinutes,
    required List<String> emplacementIds,
  }) async {
    await _client.post(
      '/rappels',
      body: _corps(
        titre: titre,
        message: message,
        dateHeure: dateHeure,
        avanceMinutes: avanceMinutes,
        emplacementIds: emplacementIds,
      ),
    );
  }

  Future<void> modifier({
    required String id,
    required String titre,
    required String message,
    required DateTime dateHeure,
    required int avanceMinutes,
    required List<String> emplacementIds,
  }) async {
    await _client.patch(
      '/rappels/$id',
      body: _corps(
        titre: titre,
        message: message,
        dateHeure: dateHeure,
        avanceMinutes: avanceMinutes,
        emplacementIds: emplacementIds,
      ),
    );
  }

  Future<void> supprimer(String id) async {
    await _client.delete('/rappels/$id');
  }
}
