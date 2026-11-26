import 'package:aqua_gestion/features/lots/data/models/lot_model.dart';
import 'package:aqua_gestion/features/suivi/data/suivi_models.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _cycle({List<Map<String, dynamic>>? bacs}) => {
  'id': '7',
  'code': 'T1',
  'espece': 'Tilapia',
  'emplacementNom': 'Bac 1',
  'effectifActuel': 300,
  'poidsMoyenG': 120.5,
  'affectations': ?bacs,
};

void main() {
  test('un cycle réparti dans trois bacs donne trois lignes de suivi', () {
    final lignes = CycleActif.parBacs(
      _cycle(
        bacs: [
          {'id': '11', 'emplacementNom': 'Bac 1', 'effectifActuel': 150},
          {'id': '12', 'emplacementNom': 'Bac 2', 'effectifActuel': 100},
          {'id': '13', 'emplacementNom': 'Bac 3', 'effectifActuel': 50},
        ],
      ),
    );

    expect(lignes.map((l) => l.affectationId), ['11', '12', '13']);
    expect(lignes.map((l) => l.emplacementNom), ['Bac 1', 'Bac 2', 'Bac 3']);
    expect(lignes.map((l) => l.effectifActuel), [150, 100, 50]);
    expect(lignes.every((l) => l.id == '7' && l.code == 'T1'), isTrue);
    expect(lignes.map((l) => l.cle).toSet().length, 3);
  });

  test('un cycle sans bac reste une seule ligne, sans bac visé', () {
    final lignes = CycleActif.parBacs(_cycle());

    expect(lignes, hasLength(1));
    expect(lignes.single.affectationId, isNull);
  });

  test('le cycle lit ses bacs et les poissons sans bac', () {
    final lot = LotModel.fromJson({
      'id': '7',
      'code': 'T1',
      'emplacementId': null,
      'effectifInitial': 300,
      'effectifActuel': 250,
      'effectifNonAffecte': 100,
      'affectations': [
        {
          'id': '11',
          'emplacementId': '4',
          'emplacementNom': 'Bac 1',
          'effectifInitial': 150,
          'effectifActuel': 150,
        },
      ],
    });

    expect(lot.emplacementId, '');
    expect(lot.effectifNonAffecte, 100);
    expect(lot.affectations.single.emplacementNom, 'Bac 1');
    expect(lot.affectations.single.effectifActuel, 150);
  });
}
