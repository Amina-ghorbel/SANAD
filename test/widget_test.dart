import 'package:flutter_test/flutter_test.dart';

import 'package:sanad_application/main.dart';

void main() {
  testWidgets('L\'application démarre sur l\'écran de connexion', (tester) async {
    await tester.pumpWidget(const SanadApp());
    await tester.pumpAndSettle();

    expect(find.text('Votre numéro de téléphone'), findsOneWidget);
  });

  testWidgets('La personne aidée voit le bouton URGENCE', (tester) async {
    await tester.pumpWidget(const SanadApp());
    await tester.pumpAndSettle();

    // Sans Firebase dans les tests : on passe par le mode démo.
    await tester.ensureVisible(find.text('Mode démo (développement)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mode démo (développement)'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Démo : Personne aidée'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Démo : Personne aidée'));
    await tester.pumpAndSettle();

    expect(find.text('URGENCE'), findsOneWidget);
    expect(find.text('Accueil'), findsWidgets);
  });
}
