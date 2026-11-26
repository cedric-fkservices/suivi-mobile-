import 'package:aqua_gestion/features/activities/data/models/activity_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('l\'heure du serveur est lue telle qu\'elle est écrite, quel que soit son fuseau', () {
    for (final texte in [
      '2026-12-02T17:00:00+01:00', // serveur à Douala
      '2026-12-02T17:00:00+00:00', // serveur en UTC
      '2026-12-02T17:00:00Z',
      '2026-12-02 17:00:00',
    ]) {
      final d = parseApiDate(texte)!;
      expect([d.year, d.month, d.day, d.hour, d.minute], [2026, 12, 2, 17, 0], reason: texte);
    }
  });

  test('une date sans heure et une valeur vide restent gérées', () {
    final jour = parseApiDate('2026-12-02')!;
    expect([jour.year, jour.month, jour.day], [2026, 12, 2]);
    expect(parseApiDate(null), isNull);
    expect(parseApiDate(''), isNull);
  });
}
