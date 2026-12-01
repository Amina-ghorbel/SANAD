// Les parcours du module Compte, avec de FAUX services (sans Firebase).
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:sanad_application/models/contact_urgence.dart';
import 'package:sanad_application/models/utilisateur.dart';
import 'package:sanad_application/screens/beneficiaire/profil_screen.dart';
import 'package:sanad_application/screens/commun/code_screen.dart';
import 'package:sanad_application/screens/commun/connexion_screen.dart';
import 'package:sanad_application/services/auth_service.dart';
import 'package:sanad_application/services/utilisateur_service.dart';
import 'package:sanad_application/theme.dart';

const _session = (uid: 'u1', telephone: '+21698123412');

class FauxAuth extends AuthService {
  FauxAuth({this.connectee, this.lectureAutomatique = false});

  Session? connectee;
  final bool lectureAutomatique;

  @override
  Session? get session => connectee;

  @override
  Future<void> envoyerCode({
    required String telephone,
    required void Function(String, int?) codeEnvoye,
    required void Function(Session) connecte,
    required void Function(ErreurConnexion) echec,
    required void Function(String) delaiDepasse,
    int? jetonRenvoi,
  }) async {
    codeEnvoye('verif-1', 1);
    if (lectureAutomatique) {
      connectee = _session;
      connecte(_session);
    }
  }

  @override
  Future<Session> validerCode(String verificationId, String code) async {
    if (code != '123456') throw const ErreurConnexion('Code incorrect. Vérifiez le SMS.');
    return connectee = _session;
  }

  @override
  Future<void> deconnecter() async => connectee = null;
}

class FauxUtilisateurs extends UtilisateurService {
  FauxUtilisateurs({this.profil, this.panne = false});

  Utilisateur? profil;
  bool panne;
  Utilisateur? cree;
  final enregistres = <(String, ContactUrgence)>[];
  final supprimes = <String>[];
  List<ContactUrgence> liste = const [];

  @override
  Future<Utilisateur?> lire(String uid) async {
    if (panne) throw Exception('pas de réseau');
    return profil;
  }

  @override
  Future<Utilisateur> creer(Utilisateur nouveau) async => cree = nouveau;

  @override
  Stream<Utilisateur?> suivre(String uid) => Stream.value(profil);

  @override
  Stream<List<ContactUrgence>> contacts(String uid) => Stream.value(liste);

  @override
  Future<void> enregistrerContact(String uid, ContactUrgence contact) async =>
      enregistres.add((uid, contact));

  @override
  Future<void> supprimerContact(String uid, String contactId) async =>
      supprimes.add(contactId);
}

Utilisateur _profil(Role role) =>
    Utilisateur(uid: 'u1', nom: 'Test', telephone: '+21698123412', role: role);

Future<void> _ouvrir(WidgetTester tester, FauxAuth auth, FauxUtilisateurs service,
    {String depart = '/connexion'}) async {
  // Un écran de téléphone en hauteur : tout est visible sans défiler.
  tester.view.physicalSize = const Size(420, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final routeur = GoRouter(initialLocation: depart, routes: [
    GoRoute(
        path: '/connexion',
        builder: (_, _) => ConnexionScreen(auth: auth, utilisateurs: service)),
    GoRoute(
        path: '/code',
        builder: (_, etat) => CodeScreen(
            telephone: etat.extra as String?, auth: auth, utilisateurs: service)),
    GoRoute(
        path: '/profil',
        builder: (_, _) => ProfilScreen(auth: auth, utilisateurs: service)),
    for (final role in Role.values)
      GoRoute(path: role.accueil, builder: (_, _) => Text('Espace ${role.name}')),
  ]);
  await tester.pumpWidget(MaterialApp.router(theme: sanadTheme(), routerConfig: routeur));
  await tester.pumpAndSettle();
}

Future<void> _saisirNumero(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField), '98 123 412');
  await tester.tap(find.text('Recevoir le code'));
  await tester.pumpAndSettle();
}

Future<void> _valider(WidgetTester tester, String code) async {
  await tester.enterText(find.byType(TextField), code);
  await tester.tap(find.text('Valider le code'));
  await tester.pumpAndSettle();
}

void main() {
  for (final role in Role.values) {
    testWidgets('code correct, profil ${role.name} existant : redirection', (tester) async {
      await _ouvrir(tester, FauxAuth(), FauxUtilisateurs(profil: _profil(role)));
      await _saisirNumero(tester);
      expect(find.text('Code envoyé au +21698123412'), findsOneWidget);
      await _valider(tester, '123456');

      expect(find.text('Espace ${role.name}'), findsOneWidget);
    });
  }

  testWidgets('code incorrect : message et on reste sur l\'écran', (tester) async {
    await _ouvrir(tester, FauxAuth(), FauxUtilisateurs());
    await _saisirNumero(tester);
    await _valider(tester, '000000');

    expect(find.text('Code incorrect. Vérifiez le SMS.'), findsOneWidget);
    expect(find.text('Valider le code'), findsOneWidget);
  });

  testWidgets('première connexion : choix du profil puis création', (tester) async {
    final service = FauxUtilisateurs();
    await _ouvrir(tester, FauxAuth(), service);
    await _saisirNumero(tester);
    await _valider(tester, '123456');

    await tester.tap(find.text('Créer mon profil'));
    await tester.pumpAndSettle();
    expect(find.text('Entrez votre nom.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Mehdi');
    await tester.tap(find.text('Intervenant'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Créer mon profil'));
    await tester.pumpAndSettle();

    expect(service.cree!.uid, 'u1');
    expect(service.cree!.role, Role.intervenant);
    expect(service.cree!.telephone, '+21698123412');
    expect(find.text('Espace intervenant'), findsOneWidget);
  });

  testWidgets('vérification automatique Android : aucun code à taper', (tester) async {
    await _ouvrir(tester, FauxAuth(lectureAutomatique: true),
        FauxUtilisateurs(profil: _profil(Role.personne)));
    await _saisirNumero(tester);

    expect(find.text('Espace personne'), findsOneWidget);
  });

  testWidgets('déjà connectée : redirection directe', (tester) async {
    await _ouvrir(tester, FauxAuth(connectee: _session),
        FauxUtilisateurs(profil: _profil(Role.professionnel)));

    expect(find.text('Espace professionnel'), findsOneWidget);
  });

  testWidgets('panne réseau : pas de nouvelle inscription, on peut réessayer',
      (tester) async {
    final service = FauxUtilisateurs(profil: _profil(Role.personne), panne: true);
    await _ouvrir(tester, FauxAuth(connectee: _session), service);

    expect(find.text('Créer mon profil'), findsNothing);
    service.panne = false;
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Espace personne'), findsOneWidget);
  });

  testWidgets('profil : ajouter un contact au format international', (tester) async {
    final service = FauxUtilisateurs(profil: _profil(Role.personne));
    await _ouvrir(tester, FauxAuth(connectee: _session), service, depart: '/profil');

    await tester.tap(find.text('Ajouter un contact'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Maman');
    await tester.enterText(find.byType(TextFormField).at(1), '22 333 444');
    await tester.tap(find.text('Enregistrer le contact'));
    await tester.pumpAndSettle();

    final (uid, contact) = service.enregistres.single;
    expect(uid, 'u1');
    expect(contact.id, isNull);
    expect(contact.versFirestore(), {'nom': 'Maman', 'telephone': '+21622333444'});
  });

  testWidgets('profil : modifier puis supprimer un contact', (tester) async {
    final service = FauxUtilisateurs(profil: _profil(Role.personne))
      ..liste = const [ContactUrgence(id: 'c1', nom: 'Papa', telephone: '+21622333444')];
    await _ouvrir(tester, FauxAuth(connectee: _session), service, depart: '/profil');

    await tester.tap(find.byTooltip('Modifier Papa'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Ali');
    await tester.tap(find.text('Enregistrer le contact'));
    await tester.pumpAndSettle();
    expect(service.enregistres.single.$2.id, 'c1');
    expect(service.enregistres.single.$2.nom, 'Ali');

    await tester.tap(find.byTooltip('Supprimer Papa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();
    expect(service.supprimes, ['c1']);
  });

  testWidgets('profil : se déconnecter ramène à la connexion', (tester) async {
    final auth = FauxAuth(connectee: _session);
    await _ouvrir(tester, auth, FauxUtilisateurs(profil: _profil(Role.personne)),
        depart: '/profil');

    await tester.tap(find.text('Se déconnecter'));
    await tester.pumpAndSettle();

    expect(auth.connectee, isNull);
    expect(find.text('Votre numéro de téléphone'), findsOneWidget);
  });
}
