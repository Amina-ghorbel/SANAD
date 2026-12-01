import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:sanad_application/models/numero_telephone.dart';
import 'package:sanad_application/models/utilisateur.dart';
import 'package:sanad_application/screens/commun/connexion_screen.dart';
import 'package:sanad_application/theme.dart';

void main() {
  group('normaliserTelephone', () {
    test('ajoute +216 à un numéro tunisien', () {
      expect(normaliserTelephone('98 123 412'), '+21698123412');
      expect(normaliserTelephone('21698123412'), '+21698123412');
      expect(normaliserTelephone('00216 98 123 412'), '+21698123412');
      expect(normaliserTelephone('+216 98-123-412'), '+21698123412');
    });

    test('garde un numéro international', () {
      expect(normaliserTelephone('+33 6 12 34 56 78'), '+33612345678');
    });

    test('refuse un numéro inutilisable', () {
      for (final saisie in ['', '1234', '981234123', '+216 98 123', 'abc', '+0123456789']) {
        expect(normaliserTelephone(saisie), isNull, reason: saisie);
      }
    });
  });

  group('Utilisateur', () {
    test('chaque rôle a sa page d\'accueil', () {
      expect(Role.personne.accueil, '/accueil');
      expect(Role.intervenant.accueil, '/besoins');
      expect(Role.professionnel.accueil, '/patients');
    });

    test('sans document ou sans rôle valide, le profil est à compléter', () {
      expect(Utilisateur.depuisDonnees('u1', null), isNull);
      expect(Utilisateur.depuisDonnees('u1', {'nom': 'Yasmine'}), isNull);
      expect(Utilisateur.depuisDonnees('u1', {'role': 'admin'}), isNull);
    });

    test('lit un document Firestore', () {
      final u = Utilisateur.depuisDonnees('u1', {
        'nom': 'Leila',
        'telephone': '+21698123412',
        'role': 'professionnel',
        'specialite': 'Neurologie',
        'estVerifie': true,
      })!;
      expect(u.role, Role.professionnel);
      expect(u.specialite, 'Neurologie');
      expect(u.estVerifie, isTrue);
    });

    test('à l\'inscription, chaque rôle n\'écrit que ses champs', () {
      Map<String, dynamic> document(Role role) => Utilisateur(
            uid: 'u1',
            nom: 'Test',
            telephone: '+21698123412',
            role: role,
            specialite: 'Neurologie',
            estVerifie: true, // ignoré : jamais décidé par l'application
          ).versFirestore();

      expect(document(Role.personne).keys,
          unorderedEquals(['nom', 'telephone', 'role', 'dateInscription']));
      expect(document(Role.intervenant)['estVerifie'], isFalse);
      expect(document(Role.intervenant).containsKey('specialite'), isFalse);
      expect(document(Role.professionnel)['estVerifie'], isFalse);
      expect(document(Role.professionnel)['specialite'], 'Neurologie');
    });
  });

  testWidgets('un numéro invalide affiche une erreur', (tester) async {
    await tester.pumpWidget(
        MaterialApp(theme: sanadTheme(), home: const ConnexionScreen()));
    await tester.enterText(find.byType(TextField), '123');
    await tester.tap(find.text('Recevoir le code'));
    await tester.pump();

    expect(find.textContaining('Entrez un numéro valide'), findsOneWidget);
  });
}
