import 'package:flutter_test/flutter_test.dart';

import 'package:sanad_application/main.dart';

void main() {
  testWidgets('L\'application démarre sur l\'écran de connexion', (tester) async {
    await tester.pumpWidget(const SanadApp());
    await tester.pumpAndSettle();

    expect(find.text('Votre numéro de téléphone'), findsOneWidget);
  });
}
