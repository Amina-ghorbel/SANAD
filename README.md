# SANAD

Application mobile d'entraide et de suivi médical pour les personnes en
situation de handicap en Tunisie. Flutter + Firebase.

Équipe : Wala Souissi, Amina Ghorbel, Ameni Boughariou, Eya Ayedi, Lina Kenoun.
Module Développement Mobile, encadrante Dr. Nesrine Zaghdoud, 2026/2027.

## Fonctionnalités

| Profil | Ce qu'il peut faire |
| --- | --- |
| Personne aidée | Déclarer un besoin en 3 appuis (texte, voix, **assistant IA** qui remplit le formulaire, même en derja), position GPS automatique, suivi en temps réel, chat avec l'intervenant, annulation tant que personne n'a accepté, évaluation, **alerte d'urgence** (SMS aux proches avec position), **détection automatique de chute**, contacts d'urgence, traitements et rappels de prise, rendez-vous, consentement médical. |
| Intervenant | Besoins proches sur une carte (urgents d'abord), acceptation (un seul intervenant par demande), avancement de la mission, chat, ticket d'achat en photo, dépôt de la pièce d'identité, note moyenne. |
| Professionnel de santé | Liste des patients qui l'ont autorisé, dossier (traitements, rendez-vous), accès coupé en temps réel si le patient retire son accord. |

## Architecture

```
lib/
  main.dart              Démarrage : Firebase, App Check, session
  router.dart            Toutes les routes (go_router), protégées par rôle
  theme.dart             Charte SANAD (couleurs, Inter, contours noirs)
  models/                Classes du diagramme UML (Besoin, Utilisateur…)
  services/              TOUT l'accès à Firebase et aux capteurs
  screens/               Un dossier par profil + commun (connexion)
  widgets/               Composants réutilisables
test/                    Tests unitaires et d'écrans
firestore.rules          Règles de sécurité par rôle
docs/                    Audit, sécurité, données
```

Règle d'architecture : un écran n'appelle jamais Firebase directement, il passe
par un service. `SessionCourante` est la seule source de vérité sur la personne
connectée et son rôle.

Technologies : Flutter (Dart 3.14), go_router, Cloud Firestore,
Firebase Authentication (téléphone), Firebase AI Logic (Gemini), App Check,
geolocator, speech_to_text, sensors_plus, flutter_map, image_picker,
flutter_local_notifications, url_launcher.

## Installation

Prérequis : Flutter (canal stable), Android Studio avec un émulateur API 35
« Google Play », un compte ayant accès au projet Firebase `sanad-eb7da`.

```bash
git clone https://github.com/Amina-ghorbel/SANAD.git
cd SANAD
flutter pub get
flutter analyze
flutter test
flutter run
```

`lib/firebase_options.dart` et `android/app/google-services.json` sont déjà
dans le dépôt : aucune variable d'environnement n'est nécessaire.

## Configuration Firebase (une seule fois)

1. **Authentication → Méthode de connexion → Téléphone** : activer, puis ajouter
   des **numéros de test** (forfait Spark : pas de vrais SMS). Exemple :
   `+216 20 000 001` / code `123456`.
2. **Firestore → Règles** : copier le contenu de `firestore.rules` et publier
   (ou `firebase deploy --only firestore:rules`).
3. **AI Logic → Gemini Developer API** : activé (niveau gratuit).
4. **App Check** : au premier lancement en debug, la console de `flutter run`
   affiche un jeton de débogage. Le copier dans **App Check → Applications →
   ⋮ → Gérer les jetons de débogage**. Sans lui, l'assistant IA fonctionne en
   mode hors ligne (mots-clés).
5. **Professionnels et intervenants** : la vérification (`estVerifie: true`) se
   fait à la main dans la console, après contrôle de
   `utilisateurs/{uid}/prive/identite`.

## Construire l'APK

```bash
flutter build apk --release
```

Fichier : `build/app/outputs/flutter-apk/app-release.apk`.

Signature : créer une clé une seule fois, puis `android/key.properties` (jamais
sur GitHub) :

```bash
keytool -genkey -v -keystore %USERPROFILE%\sanad-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias sanad
```

```properties
storeFile=C:/Users/<vous>/sanad-release.jks
storePassword=...
keyAlias=sanad
keyPassword=...
```

Sans ce fichier, l'APK release est signé avec la clé de debug.

## Tester les parcours

1. Téléphone A : numéro de test → profil **Personne aidée** → ajouter un contact
   d'urgence → déclarer un besoin (dictée ou « Remplir pour moi »).
2. Téléphone B : autre numéro de test → profil **Intervenant** → la demande
   apparaît → Accepter → Démarrer → chat → Terminer.
3. Téléphone A : le suivi change seul → évaluer l'intervenant.
4. Alerte : bouton URGENCE ; chute : secouer puis poser le téléphone ne
   déclenche rien, une vraie chute ouvre l'alerte avec 20 s pour annuler.

Plus de détails : `docs/AUDIT.md` (état du projet) et `docs/SECURITE.md`.
