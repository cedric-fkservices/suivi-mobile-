import 'package:aqua_gestion/features/patron/presentation/parametres_screens.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('les tailles de bols saisies sont nettoyées et triées', () {
    expect(tailleBols('25, 50 ; 100 500 100'), [500, 100, 50, 25]);
    expect(tailleBols(''), isEmpty);
    expect(tailleBols('0, abc'), isEmpty);
  });
}
