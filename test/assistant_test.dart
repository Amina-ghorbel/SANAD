import 'package:flutter_test/flutter_test.dart';
import 'package:sanad_application/models/besoin.dart';
import 'package:sanad_application/services/assistant_service.dart';

/// Tests de l'analyse de secours (sans Internet) de l'assistant IA.
void main() {
  test('français : pharmacie urgente', () {
    final r = AssistantService.analyseLocale(
        "J'ai besoin de quelqu'un pour aller chercher mes médicaments, c'est urgent, j'ai plus de Doliprane");
    expect(r.categorie, Categorie.pharmacie);
    expect(r.estUrgent, isTrue);
    expect(r.parIA, isFalse);
  });

  test('derja en lettres latines : courses', () {
    final r = AssistantService.analyseLocale('nheb chkoun yjibli khobz w hlib');
    expect(r.categorie, Categorie.courses);
    expect(r.estUrgent, isFalse);
  });

  test('arabe : transport urgent', () {
    final r = AssistantService.analyseLocale('نحب نمشي للسبيطار توا ضروري');
    expect(r.categorie, Categorie.transport);
    expect(r.estUrgent, isTrue);
  });

  test('budget cité en dinars', () {
    final r = AssistantService.analyseLocale('des courses au marché, budget 20 dinars');
    expect(r.categorie, Categorie.courses);
    expect(r.budget, 20);
  });

  test('rien de reconnu : autre', () {
    expect(AssistantService.analyseLocale('réparer ma porte').categorie, Categorie.autre);
  });
}
