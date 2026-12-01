import 'package:flutter_test/flutter_test.dart';

import 'package:sanad_application/main.dart';

void main() {
  testWidgets('L\'application démarre sur l\'écran de connexion', (tester) async {
    await tester.pumpWidget(const SanadApp());
    await tester.pumpAndSettle();

    expect(find.text('Connexion par SMS'), findsOneWidget);
  });

  testWidgets('La personne aidée voit le bouton URGENCE', (tester) async {
    await tester.pumpWidget(const SanadApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Recevoir le code'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Je suis une personne aidée'));
    await tester.pumpAndSettle();

    expect(find.text('URGENCE'), findsOneWidget);
    expect(find.text('Accueil'), findsWidgets);
  });
}
