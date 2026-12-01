# SANAD – L'idée du projet et le plan de développement

> Module Développement Mobile · Encadrante : Dr. Nesrine Zaghdoud · 2026/2027
> Équipe : Wala Souissi · Amina Ghorbel · Ameni Boughariou · Eya Ayedi · Lina Kenoun

---

## 1. L'idée du projet

**SANAD** (« soutien » en arabe) est une application mobile d'**entraide** et de **suivi médical** pour les personnes en situation de handicap en Tunisie.

> **Déclarer un besoin, être aidé, suivre sa santé.**

### Le problème

- Les personnes en situation de handicap **dépendent de leur entourage** pour le quotidien : courses, pharmacie, transport, démarches.
- Il n'existe **aucun moyen fiable** de trouver rapidement une personne vérifiée et proche pour aider : on passe par des appels, les groupes Facebook ou le hasard.
- Le **suivi médical est dispersé** : ordonnances papier, rendez-vous oubliés, peu de lien avec le médecin entre deux consultations.

### La solution

| Fonction | Ce que fait SANAD |
|---|---|
| **Déclarer** | La personne décrit son besoin en 3 appuis maximum, par icônes ou à la voix |
| **Mise en relation** | Les intervenants vérifiés et proches reçoivent la demande ; **un seul** peut l'accepter |
| **Suivi** | Statut en temps réel (en attente → acceptée → en cours → terminée), chat, ticket d'achat |
| **Santé** | Traitements, rappels de prise, rendez-vous, partagés avec le médecin **seulement avec le consentement** du patient |
| **Urgence** | Un appui envoie un SMS avec la position aux proches, sans Internet et sans que le proche ait un compte |

### Les utilisateurs (personas)

| Profil | Persona | Ce qu'il fait dans SANAD |
|---|---|---|
| Personne en situation de handicap | **Yasmine**, 28 ans, en fauteuil roulant | Déclare un besoin, suit la demande, chatte, évalue, gère sa santé, autorise son médecin, déclenche une alerte |
| Intervenant | **Mehdi**, 22 ans, étudiant bénévole | Voit les besoins proches, accepte, met à jour le statut, joint le ticket d'achat |
| Professionnel de santé | **Dr Leila Ben Salah** | Voit **uniquement** les patients qui l'ont autorisée, ajoute traitements et rendez-vous |
| Proche (sans compte) | La famille | Reçoit l'alerte d'urgence par SMS |

### Les règles clés (elles viennent de notre analyse et de nos diagrammes UML)

1. **Un seul intervenant par demande** : l'acceptation passe par une transaction Firestore.
2. **Les données médicales sont séparées** des données d'entraide.
3. **Aucun accès médical sans consentement actif** du patient.
4. **Accessibilité d'abord** : zones tactiles d'au moins 48 dp, contraste WCAG AA, une icône toujours accompagnée d'un texte, compatibilité TalkBack, 3 appuis maximum.
5. **Urgence** : SMS envoyé en moins de 10 s, même sans Internet.

---

## 2. Ce qui est déjà fait

| Semaine | Livrable |
|---|---|
| S1 | Problème, objectifs, choix Flutter + Firebase, installation |
| S2 | Personas, MVP (MoSCoW), SWOT, étude de marché |
| S3 | Diagrammes UML : cas d'utilisation, classes, séquences |
| S4 | Design : inspiration, charte graphique, arborescence, 12 maquettes, prototype cliquable |

**Dans le code (`sanad_application/lib`)**, voici ce qui existe déjà :

- **Socle** : `theme.dart` (charte), `router.dart` (go_router, 3 barres de navigation), `SanadShell`, `SanadButton`, `SanadCard`, `UrgenceButton`.
- **Entraide** :
  - le modèle `Besoin` et le service `BesoinService` (déclarer, suivre en temps réel, accepter par transaction, changer le statut) ;
  - les écrans Accueil, Déclarer, Mes demandes, Suivi, Besoins proches et Mission.
- **Provisoire** : `demo.dart` (`yasmine-test` / `mehdi-test`) remplace la connexion en attendant ; les autres écrans sont encore des `EcranAFaire`.

---

## 3. Ce qu'on doit faire maintenant (semaines 5 et 6)

**Objectif de la phase** : coder le MVP. **Chaque membre s'occupe de ses interfaces et de tout leur backend** (écrans, service Firebase, collections, tests).

**Objectif 5 (cette semaine)** : présenter brièvement les **modules** de l'application et **détailler le code des fonctionnalités les plus importantes**. Il n'y a pas de compte rendu à rendre.

### 3.1 Installation (chaque membre)

- [ ] Flutter, Android Studio avec un émulateur, VS Code avec l'extension Flutter (`flutter doctor` sans erreur)
- [ ] **Mode développeur de Windows** activé (`start ms-settings:developers`)
- [ ] Node.js, puis `npm install -g firebase-tools`, puis `firebase login`
- [ ] `dart pub global activate flutterfire_cli`, avec `%LOCALAPPDATA%\Pub\Cache\bin` ajouté au PATH
- [ ] Cloner le dépôt GitHub, puis `flutter pub get`
- [ ] Une seule fois pour l'équipe : `flutterfire configure` (projet **SANAD**, plateforme android), puis pousser `lib/firebase_options.dart`

### 3.2 Organisation du code

```
lib/
  main.dart · router.dart · theme.dart · demo.dart
  models/        → classes du diagramme UML (Besoin, Utilisateur, Traitement…)
  services/      → accès Firebase (un service par module)
  widgets/       → composants réutilisables (SanadCard, SanadButton…)
  screens/
    commun/        → connexion, code et profil
    beneficiaire/  → accueil, déclarer, demandes, suivi, chat, santé, profil, alerte
    intervenant/   → besoins, missions, mission
    professionnel/ → patients, dossier
```

### 3.3 Le contrat de données Firestore (à respecter par tout le monde)

| Collection | Champs |
|---|---|
| `utilisateurs/{uid}` | `nom`, `telephone`, `role` (`personne` \| `intervenant` \| `professionnel`), `dateInscription`. Intervenant : `estVerifie`, `pieceIdentiteUrl`, `position` (GeoPoint). Professionnel : `specialite`, `estVerifie` |
| `utilisateurs/{uid}/contactsUrgence/{id}` | `nom`, `telephone` |
| `besoins/{id}` | `categorie`, `description`, `demandeurId`, `budget`, `estBenevole`, `statut` (`enAttente` \| `accepte` \| `enCours` \| `termine`), `intervenantId`, `dateCreation`, `lieu` (GeoPoint, à ajouter) |
| `besoins/{id}/messages/{id}` | `contenu`, `expediteurId`, `dateEnvoi` |
| `avis/{id}` | `besoinId`, `intervenantId`, `note` (1 à 5), `commentaire`, `date` |
| `alertes/{id}` | `demandeurId`, `dateHeure`, `position` (GeoPoint ou null), `smsEnvoyes` |
| `dossiers/{patientId}` | `derniereMiseAJour` |
| `dossiers/{patientId}/traitements/{id}` | `medicament`, `posologie`, `heuresRappel`, `dateDebut`, `dateFin` |
| `dossiers/{patientId}/rendezVous/{id}` | `dateHeure`, `lieu`, `motif` |
| `consentements/{patientId}_{proId}` | `patientId`, `proId`, `dateAccord`, `estActif` |

> On ne renomme **jamais** un champ sans prévenir toute l'équipe.

---

## 4. Répartition : chacune ses interfaces et son backend

### Wala — Compte et connexion
**Interfaces** : Connexion (s01) · Code et choix du profil (s02) · Mon profil avec les contacts d'urgence (s12)

**Backend** : Firebase Authentication (SMS), collection `utilisateurs`, rôle et redirection, sous-collection `contactsUrgence`

- [ ] Activer la méthode Téléphone et ajouter des **numéros de test** dans Firebase
- [ ] `verifyPhoneNumber` → `codeSent` → `signInWithCredential`
- [ ] Créer ou lire le document `utilisateurs/{uid}` et rediriger selon le `role`
- [ ] Profil : ajouter, modifier et supprimer des contacts d'urgence
- [ ] Remplacer `demo.dart` par `FirebaseAuth.instance.currentUser!.uid` (en dernier, avec l'équipe)


**Code à présenter** : l'enchaînement de la vérification par SMS et la redirection selon le rôle.

### Amina — Déclarer et urgence
**Interfaces** : Accueil (s03) · Déclarer un besoin (s04) · Alerte d'urgence (s06)

**Backend** : `BesoinService.declarer`, dictée vocale, envoi du SMS d'urgence, collection `alertes`

- [ ] Ajouter la **dictée vocale** (`speech_to_text`) dans Déclarer
- [ ] Ajouter le **lieu** (`geolocator`) au besoin
- [ ] Alerte : position GPS, puis **SMS natif** à chaque contact d'urgence, puis enregistrement dans `alertes` (après l'envoi)
- [ ] Écran de confirmation « Alerte envoyée »


**Code à présenter** : `declarer()` et la boucle d'envoi des SMS d'urgence.

### Eya — Suivi, chat et évaluation
**Interfaces** : Mes demandes · Suivi de la demande (s05) · Chat · Évaluer l'intervenant

**Backend** : `suivre()` en temps réel, sous-collection `messages`, collection `avis`

- [ ] Améliorer le suivi selon la maquette (étapes, carte de l'intervenant)
- [ ] **Chat** : `StreamBuilder` sur `messages`, triés par `dateEnvoi`, avec envoi d'un message
- [ ] **Évaluer** : note de 1 à 5 et commentaire, enregistrés dans `avis`, possible seulement si le statut est `termine`


**Code à présenter** : `StreamBuilder` et `snapshots()`, c'est-à-dire le temps réel.

### Ameni — Espace intervenant
**Interfaces** : Besoins près de vous (s08) · Mission (s09) · Mes missions · Profil intervenant

**Backend** : géolocalisation et carte, transaction `accepter()`, `changerStatut()`, ticket d'achat

- [ ] Carte (`flutter_map` + OpenStreetMap) et filtre par distance (`geolocator`)
- [ ] Liste « Mes missions » (besoins dont `intervenantId` est l'intervenant connecté)
- [ ] Ticket d'achat : photo (`image_picker`) et montant. Attention : Cloud Storage nécessite le forfait Blaze, à décider en équipe
- [ ] Profil : vérification de la pièce d'identité, note moyenne


**Code à présenter** : la **transaction** `accepter()` (un seul intervenant par demande).

### Lina — Santé et professionnel de santé
**Interfaces** : Ma santé (s07) · Mes patients (s10) · Dossier patient (s11) · Profil professionnel

**Backend** : collections `dossiers` (traitements, rendez-vous) et `consentements`, rappels de prise

- [ ] Ma santé : onglets Traitements, Rendez-vous et Médecins (`TabBar`)
- [ ] Rappels de prise (`flutter_local_notifications`)
- [ ] Méthodes `accorderConsentement` et `revoquerConsentement`, utilisées par le profil de Wala
- [ ] Professionnel : liste des patients ayant un consentement actif, puis dossier, avec ajout de traitement et de rendez-vous


**Code à présenter** : la vérification du consentement avant tout accès au dossier.

---

## 5. Points de contact entre les membres

| Entre | Ce qu'il faut se mettre d'accord |
|---|---|
| Wala ↔ toutes | La connexion remplace `demo.dart`. En attendant, garder `yasmine-test` et `mehdi-test` |
| Wala ↔ Amina | Les contacts d'urgence (`nom`, `telephone`) écrits par Wala sont lus par l'alerte d'Amina |
| Wala ↔ Lina | L'interrupteur « Médecins autorisés » du profil appelle les méthodes de consentement de Lina |
| Amina ↔ Eya ↔ Ameni | Le même document `besoins` : Amina le crée, Ameni change son statut, Eya l'affiche |

---

## 6. Règles de travail (Git)

1. **Une branche par personne** : `wala-connexion`, `amina-declarer-urgence`, `eya-suivi-chat`, `ameni-intervenant`, `lina-sante`.
2. Chacune ne modifie que **ses fichiers** : son dossier `screens/…`, son service, ses modèles.
3. **`router.dart`** : modifier uniquement les routes de ses propres écrans, et prévenir avant de pousser.
4. **`theme.dart`, `widgets/`, `models/besoin.dart`** sont partagés : on peut ajouter, mais pas modifier le travail d'une autre sans le lui demander.
5. Avant chaque fusion : `flutter analyze` sans erreur, et l'application se lance.
6. Commits courts et clairs, en français, par exemple « Chat : envoi d'un message ».

---

## 7. Calendrier

| Quand | Objectif |
|---|---|
| **Semaine 5 (objectif 5)** | Chaque membre a **au moins un écran qui fonctionne avec Firebase** et présente son module et son code clé |
| **Semaine 6** | Toutes les fonctionnalités MUST terminées, connexion branchée partout, règles de sécurité Firestore par rôle |
| **Semaine 7** | Tests sur un vrai téléphone (avec TalkBack), corrections, **APK final**, préparation de la démo |

---

## 8. Présentation de l'objectif 5 (environ 12 minutes)

| Ordre | Qui | Contenu |
|---|---|---|
| 1 | Amina | Introduction : les modules de SANAD et l'architecture (Flutter, go_router, Firebase) |
| 2 | Wala | Module compte : connexion par SMS, avec le code de vérification et de redirection |
| 3 | Amina | Module déclarer et urgence : `declarer()` et l'envoi des SMS d'urgence |
| 4 | Eya | Module suivi : temps réel avec `StreamBuilder`, et le chat |
| 5 | Ameni | Module intervenant : la transaction `accepter()` |
| 6 | Lina | Module santé : le consentement et le dossier patient |
| 7 | Toutes | Démo en direct : déclarer → accepter → le suivi change tout seul |

Pour chaque module, montrer : **à quoi il sert → ses écrans → un extrait de code expliqué ligne par ligne.**
