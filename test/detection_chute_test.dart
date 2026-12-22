import 'package:flutter_test/flutter_test.dart';
import 'package:sanad_application/services/detection_chute.dart';

/// Rejoue des mesures d'accéléromètre (une toutes les 20 ms).
bool rejouer(AnalyseurChute a, List<double> normes) {
  var t = DateTime(2026);
  var detectee = false;
  for (final n in normes) {
    if (a.ajouter(0, 0, n, t)) detectee = true;
    t = t.add(const Duration(milliseconds: 20));
  }
  return detectee;
}

List<double> repeter(double valeur, int fois) => List.filled(fois, valeur);

void main() {
  test('chute libre + choc + immobilité = chute détectée', () {
    final mesures = [
      ...repeter(9.8, 20), // debout
      ...repeter(1.0, 15), // chute libre (0,3 s)
      ...repeter(35.0, 3), // choc au sol
      ...repeter(9.8, 120), // immobile 2,4 s
    ];
    expect(rejouer(AnalyseurChute(), mesures), isTrue);
  });

  test('téléphone posé brusquement sur la table : pas de chute libre, pas d\'alerte', () {
    final mesures = [...repeter(9.8, 20), ...repeter(30.0, 3), ...repeter(9.8, 150)];
    expect(rejouer(AnalyseurChute(), mesures), isFalse);
  });

  test('chute puis la personne se relève et marche : pas d\'alerte', () {
    final marche = [for (var i = 0; i < 400; i++) i.isEven ? 14.0 : 6.0];
    final mesures = [...repeter(9.8, 20), ...repeter(1.0, 15), ...repeter(35.0, 3), ...marche];
    expect(rejouer(AnalyseurChute(), mesures), isFalse);
  });

  test('chute libre sans choc dans la seconde : ignorée', () {
    final mesures = [...repeter(1.0, 15), ...repeter(9.8, 60), ...repeter(35.0, 3), ...repeter(9.8, 150)];
    expect(rejouer(AnalyseurChute(), mesures), isFalse);
  });
}
