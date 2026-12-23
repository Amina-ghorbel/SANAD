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

## Télécharger l'APK

APK prêt à installer (version finale) :
[SANAD.apk](https://github.com/Amina-ghorbel/SANAD/raw/apk/SANAD.apk)

Comptes de test (code de vérification `123456`) :

| Numéro | Profil |
| --- | --- |
| +216 20 000 001 | Personne aidée |
| +216 20 000 002 | Intervenant |
| +216 20 000 003 | Professionnel de santé |

## Frontend (application Flutter) : installation et exécution

Prérequis : Flutter (canal stable, Dart 3.14), Git, Android Studio avec un
émulateur Android API 35 « Google Play » ou un téléphone Android en mode
développeur.

1. Récupérer le code et les dépendances :

   ```bash
   git clone https://github.com/Amina-ghorbel/SANAD.git
   cd SANAD
   flutter pub get
   ```

2. Vérifier le code et lancer les tests :

   ```bash
   flutter analyze
   flutter test
   ```

3. Lancer l'application (émulateur démarré ou téléphone branché) :

   ```bash
   flutter devices
   flutter run
   ```

4. Construire l'APK :

   ```bash
   flutter build apk --release
   ```

   Fichier produit : `build/app/outputs/flutter-apk/app-release.apk`.

`lib/firebase_options.dart` et `android/app/google-services.json` sont déjà
dans le dépôt : l'application se connecte au backend sans variable
d'environnement.

## Backend (Firebase) : installation et exécution

Le backend est **sans serveur** : il n'y a pas de serveur à lancer. Il repose
sur le projet Firebase `sanad-eb7da` (forfait Spark gratuit) :

| Service | Rôle |
| --- | --- |
| Authentication (téléphone) | Connexion par numéro et code SMS |
| Cloud Firestore | Base de données temps réel (`utilisateurs`, `besoins`, `avis`, `alertes`, `consentements`, `dossiers`) |
| `firestore.rules` | Logique métier et sécurité côté serveur, par rôle |
| AI Logic (Gemini) | Assistant qui transforme la demande dictée en formulaire |
| App Check | Seule l'application SANAD peut appeler le backend |

La logique d'accès aux données est dans `lib/services/` (13 services Dart).

Mise en place, une seule fois, dans la [console Firebase](https://console.firebase.google.com/project/sanad-eb7da) :

1. **Authentication → Méthode de connexion → Téléphone** : activer, puis
   ajouter les **numéros de test** ci-dessus (forfait Spark : pas de vrais SMS).
2. **Firestore → Règles** : coller le contenu de `firestore.rules` puis
   **Publier**. Ou, en ligne de commande :

   ```bash
   npm install -g firebase-tools
   firebase login
   firebase deploy --only firestore:rules --project sanad-eb7da
   ```

3. **AI Logic → Gemini Developer API** : activer (niveau gratuit).
4. **App Check** : au premier `flutter run` en debug, la console affiche un
   jeton de débogage (ligne `DebugAppCheckProvider`). L'ajouter dans
   **App Check → Applications → ⋮ → Gérer les jetons de débogage**. Sans lui,
   l'assistant IA passe en mode hors ligne (mots-clés).
5. **Professionnels et intervenants** : la vérification (`estVerifie: true`) se
   fait à la main dans Firestore, après contrôle de
   `utilisateurs/{uid}/prive/identite`.

### Signature de l'APK (facultatif)

Sans `android/key.properties`, l'APK release est signé avec la clé de debug.
Pour une clé propre (fichier jamais envoyé sur GitHub) :

```bash
keytool -genkey -v -keystore %USERPROFILE%\sanad-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias sanad
```

```properties
storeFile=C:/Users/<vous>/sanad-release.jks
storePassword=...
keyAlias=sanad
keyPassword=...
```

## Tester les parcours

1. Téléphone A : numéro de test → profil **Personne aidée** → ajouter un contact
   d'urgence → déclarer un besoin (dictée ou « Remplir pour moi »).
2. Téléphone B : autre numéro de test → profil **Intervenant** → la demande
   apparaît → Accepter → Démarrer → chat → Terminer.
3. Téléphone A : le suivi change seul → évaluer l'intervenant.
4. Alerte : bouton URGENCE ; chute : secouer puis poser le téléphone ne
   déclenche rien, une vraie chute ouvre l'alerte avec 20 s pour annuler.

Plus de détails : `docs/AUDIT.md` (état du projet) et `docs/SECURITE.md`.
