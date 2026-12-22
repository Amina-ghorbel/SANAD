# SANAD : dossier technique final

Application mobile d'entraide et de suivi médical pour les personnes en situation
de handicap en Tunisie.

- **Équipe :** Wala Souissi, Amina Ghorbel, Ameni Boughariou, Eya Ayedi, Lina Kenoun
- **Module :** Développement Mobile, encadrante Dr. Nesrine Zaghdoud, 2026/2027
- **Dépôt :** https://github.com/Amina-ghorbel/SANAD (branche de finalisation : `amina-assistant-ia`)
- **État au 22/12/2026 :** code finalisé et enregistré dans git. La compilation et les
  tests doivent encore être lancés sur le poste de l'équipe (voir §11).

---

## 1. Le projet en une phrase

SANAD permet à une personne en situation de handicap de **demander de l'aide en
3 appuis (ou en une phrase)**, d'**alerter ses proches en cas d'urgence ou de
chute**, et de **partager son suivi médical** avec les médecins qu'elle autorise.

Trois profils utilisent l'application :

| Profil | Rôle | Couleur |
| --- | --- | --- |
| Personne aidée | Déclare des besoins, suit sa santé, déclenche l'alerte | Orange `#F6A04D` |
| Intervenant | Bénévole ou aidant rémunéré qui réalise les missions | Corail `#E8735A` |
| Professionnel de santé | Médecin qui suit ses patients avec leur accord | Vert `#5FC38A` |

---

## 2. Historique des livrables

| Étape | Livrable | Contenu |
| --- | --- | --- |
| Semaine 2 | Analyse stratégique (PPTX + script 5 personnes) | Problème, cibles, concurrence, choix technologiques |
| Semaine 3 | Conception UML (PPTX, PDF, sources PlantUML, script) | Cas d'utilisation, classes, séquences ; choix du SMS pour l'alerte |
| Semaine 4 | Design et navigation (PPTX v2 animé, prototype HTML cliquable, script 4 personnes) | Maquettes, arborescence, navigation par profil |
| Objectif 5 | Développement (PPTX 20 slides, script d'Amina, plan de développement PDF) | Les 5 modules et le code commenté des fonctionnalités clés |
| Sécurité | Analyse MobSF (PPTX/PDF 14 slides, script 5 personnes) | Score 49/100, vulnérabilités, 4 solutions, plan d'action |
| Finalisation | Code complet + README + docs/AUDIT.md + docs/SECURITE.md | Ce document |

---

## 3. Technologies

| Domaine | Choix | Pourquoi |
| --- | --- | --- |
| Application | Flutter (Dart 3.14), `material_ui` | Une base de code, Android d'abord |
| Navigation | `go_router` 18 (StatefulShellRoute) | Une barre d'onglets par profil, routes protégées |
| Base de données | Cloud Firestore | Temps réel (suivi, chat), cache hors ligne |
| Connexion | Firebase Authentication (téléphone, SMS) | Pas de mot de passe : adapté au public |
| Intelligence artificielle | Firebase AI Logic (Gemini Developer API, `gemini-3.5-flash-lite`) | Comprendre une demande dictée, même en derja |
| Protection des API | Firebase App Check | Seule la vraie application peut appeler Gemini |
| Capteurs | `geolocator`, `speech_to_text`, `sensors_plus` | GPS, dictée, détection de chute |
| Cartes | `flutter_map` + OpenStreetMap | Gratuit, sans clé |
| Photos | `image_picker` | Ticket d'achat, pièce d'identité |
| Rappels | `flutter_local_notifications` + `timezone` | Prise de médicaments |
| SMS et appels | `url_launcher` (`sms:`, `tel:`) | L'alerte part du téléphone, sans serveur |
| Forfait Firebase | Spark (gratuit) | Pas de Cloud Functions ni de Storage |

---

## 4. Architecture

```
lib/
  main.dart               Démarrage : Firebase → App Check → SessionCourante
  router.dart             Toutes les routes, protégées par rôle
  theme.dart              Charte graphique SANAD
  models/                 Classes du diagramme UML
  services/               TOUT l'accès à Firebase et aux capteurs
  screens/
    commun/               Connexion, code SMS et choix du profil
    beneficiaire/         Personne aidée (accueil, déclarer, suivi, chat,
                          évaluer, urgence, santé, profil)
    intervenant/          Besoins proches, mission, mes missions, profil
    professionnel/        Mes patients, dossier patient, profil
  widgets/                Composants réutilisables
test/                     Tests unitaires et d'écrans
firestore.rules           Règles de sécurité par rôle
docs/                     AUDIT.md, SECURITE.md
```

**Trois règles d'architecture**

1. **Un écran n'appelle jamais Firebase directement** : il passe par un service
   (`BesoinService`, `UrgenceService`, `SanteService`…). Changer la base ne touche
   pas les écrans.
2. **`SessionCourante` est la seule source de vérité** sur la personne connectée et
   son rôle. Elle écoute `FirebaseAuth.authStateChanges()` et le document
   `utilisateurs/{uid}` en temps réel.
3. **Le routeur protège les pages** : `redirect` envoie une personne non connectée vers
   `/connexion`, et chaque rôle ne voit que ses pages.

```
Écran ──► Service ──► Firestore / Auth / Gemini / capteurs
  ▲                         │
  └──── Stream (temps réel) ┘
```

---

## 5. Les modules

| Module | Responsable | Écrans | Services |
| --- | --- | --- | --- |
| Compte et connexion | Wala | Connexion, Code SMS + choix du profil, Profil (contacts d'urgence, détection de chute) | `AuthService`, `UtilisateurService`, `SessionCourante` |
| Déclarer et Urgence | Amina | Accueil, Déclarer un besoin, Alerte d'urgence | `BesoinService`, `LocalisationService`, `UrgenceService`, `AssistantService`, `DetectionChute` |
| Suivi, chat, évaluation | Eya | Mes demandes, Suivi, Chat, Évaluer | `ChatService`, `AvisService` |
| Espace intervenant | Ameni | Besoins proches (carte), Mission, Mes missions, Profil | `MissionService` |
| Santé et professionnel | Lina | Ma santé, Mes patients, Dossier patient, Profil pro | `SanteService`, `RappelService` |

### Routes

| Profil | Routes |
| --- | --- |
| Tous | `/connexion`, `/code` |
| Personne aidée | `/accueil`, `/accueil/declarer?categorie=…&voix=1`, `/demandes`, `/demandes/:id`, `/demandes/:id/chat`, `/demandes/:id/evaluer`, `/sante`, `/profil`, `/urgence?chute=1` |
| Intervenant | `/besoins`, `/besoins/:id`, `/besoins/:id/chat`, `/missions`, `/missions/:id`, `/missions/:id/chat`, `/intervenant/profil` |
| Professionnel | `/patients`, `/patients/:id`, `/pro/profil` |

---

## 6. Fonctionnalités clés et leur fonctionnement

### 6.1 Déclarer un besoin en 3 appuis
1. Tuile de catégorie sur l'accueil.
2. Description (texte, suggestions ou dictée), position GPS automatique, budget, bénévole, urgent, puis « Vérifier et envoyer ».
3. Récapitulatif, puis « Confirmer l'envoi ».

`BesoinService.declarer()` ajoute le document. `versFirestore()` convertit la
classe UML et la date vient du serveur (`serverTimestamp`).

### 6.2 Assistant IA (nouveau)
- La personne parle ; à la fin de la dictée, `AssistantService.comprendre()` envoie la phrase à Gemini.
- Gemini doit répondre en **JSON imposé par un schéma** : `categorie` (énumération), `description`, `estUrgent`, `budget`. La réponse correspond toujours au modèle `Besoin`.
- La consigne gère le **français, la derja et l'arabe mélangés**.
- **Analyse de secours hors ligne** : si Gemini ne répond pas en 8 s, une analyse par mots-clés (français, derja latine, arabe) prend le relais. La démo ne peut pas échouer.
- Une carte violette affiche « SANAD a compris », avec des pastilles (catégorie, urgent, budget, « IA Gemini » ou « Hors ligne »).

### 6.3 Alerte d'urgence
- Compte à rebours de 5 s (annulable), puis GPS et contacts lus **en parallèle** (`(a, b).wait` de Dart 3).
- Un seul SMS à tous les contacts, avec un lien Google Maps.
- Enregistrement dans `alertes` **après** l'envoi (`.ignore()`) : Internet ne retarde jamais l'alerte.
- Sans contact enregistré : l'écran propose d'appeler le SAMU (190).

### 6.4 Détection de chute (nouveau)
- **Algorithme** (`AnalyseurChute`) en 3 temps sur l'accéléromètre :
  1. chute libre (< 3 m/s²) ;
  2. choc (> 25 m/s²) dans la seconde qui suit ;
  3. immobilité (~9,81 m/s²) pendant 2 s.
- Si la personne se relève et bouge, pas d'alerte.
- Après une chute, l'écran d'alerte s'ouvre seul avec **20 s** pour annuler.
- Désactivable dans le profil ; le capteur est coupé quand l'application est en arrière-plan.

### 6.5 Mission (intervenant)
- **Acceptation par transaction Firestore** : un seul intervenant par demande.
- Transitions contrôlées : `accepte` → `enCours` → `termine`.
- Ticket d'achat en photo, compressée et stockée en base64 (forfait Spark, sans Storage).
- Chat avec la personne aidée (le même fil des deux côtés).

### 6.6 Suivi, chat, évaluation
- Le suivi est mis à jour en temps réel (`snapshots()`).
- La personne peut annuler sa demande tant que personne ne l'a acceptée (transaction).
- Évaluation de 1 à 5, une seule fois, uniquement quand la mission est terminée.

### 6.7 Santé
- Traitements avec heures de rappel (notifications quotidiennes, **privées sur l'écran verrouillé**) et rendez-vous.
- **Consentement** : le patient autorise ou révoque un médecin vérifié. L'accès est coupé en temps réel.

---

## 7. Modèle de données Firestore

| Collection | Champs principaux | Écrit par |
| --- | --- | --- |
| `utilisateurs/{uid}` | nom, telephone, role, estVerifie, specialite, detectionChute, position, pieceIdentiteDeposee | soi-même (jamais role/estVerifie après création) |
| `utilisateurs/{uid}/contactsUrgence` | nom, telephone | soi-même |
| `utilisateurs/{uid}/prive/identite` | photoBase64, date | soi-même (lu par l'admin) |
| `besoins/{id}` | categorie, description, demandeurId, budget, estBenevole, estUrgent, lieu (GeoPoint), statut, intervenantId, dateCreation, dateFin, ticket* | personne aidée puis intervenant |
| `besoins/{id}/messages` | contenu, expediteurId, dateEnvoi | les 2 participants |
| `avis/{besoinId}` | besoinId, intervenantId, note, commentaire, date | personne aidée |
| `alertes/{id}` | demandeurId, dateHeure, position, smsEnvoyes | personne aidée |
| `consentements/{patientId}_{proId}` | patientId, proId, estActif, dateAccord | patient |
| `dossiers/{patientId}` + `traitements`, `rendezVous` | medicament, posologie, heuresRappel… / dateHeure, lieu, motif | patient ou médecin autorisé |

Statuts d'un besoin : `enAttente` → `accepte` → `enCours` → `termine`, ou
`annule` (depuis `enAttente` seulement).

---

## 8. Sécurité

### 8.1 Règles Firestore (`firestore.rules`)
Tout est **interdit par défaut** ; seuls les accès suivants sont ouverts :

| Collection | Lire | Écrire |
| --- | --- | --- |
| `utilisateurs` | personne connectée | soi-même, sans rôle ni vérification |
| `contactsUrgence`, `prive` | soi-même | soi-même |
| `besoins` | demandeur, intervenant assigné, intervenants si en attente | créer pour soi ; accepter (un seul) ; avancer sa mission ; annuler la sienne |
| `messages` | les 2 participants | les 2 participants, 1 000 caractères max |
| `avis` | personne connectée | demandeur, mission terminée, note 1 à 5, une fois |
| `alertes` | son auteur | créer pour soi |
| `consentements` | patient et médecin | patient seulement |
| `dossiers/**` | patient ou médecin avec consentement actif | idem |

### 8.2 Réponse au rapport MobSF (score 49/100, risque moyen)

| Constat | Correction |
| --- | --- |
| Signé avec le certificat de debug (haute) | Signature release par `android/key.properties` (hors Git) |
| Installable sur Android 7, minSdk 24 (haute) | À valider en équipe (minSdk 29 exclut les téléphones d'avant 2019) |
| `allowBackup` absent | `allowBackup="false"`, `fullBackupContent="false"` |
| Trafic non chiffré possible | `usesCleartextTraffic="false"` |
| Clé API Firebase visible + base ouverte | Règles par rôle + App Check |
| Données de santé sur l'écran verrouillé | Notifications `NotificationVisibility.private` |
| Pièce d'identité lisible dans le profil | Déplacée dans `prive/identite` |
| Stack canary / RELRO sur `libapp.so` | Faux positif (non applicable au code Dart) |

### 8.3 Autres protections
- Plus de « mode démo » ni d'identifiants factices.
- Routes protégées par rôle (`SessionCourante.redirection`, testée).
- Les messages d'erreur ne montrent jamais de détail technique (`messageErreur()`).

---

## 9. Audit de finalisation : problèmes corrigés

| # | Problème | Correction |
| --- | --- | --- |
| 1 | Identifiants de démo dans 11 écrans et services | `SessionCourante`, `demo.dart` supprimé |
| 2 | Mode démo contournant la connexion | Supprimé |
| 3 | Routes non protégées | `redirect` par rôle + tests |
| 4 | Base ouverte jusqu'au 31/01/2027 | Règles par rôle |
| 5 | Pièce d'identité exposée | Document privé |
| 6 | Pas de chat ni de déconnexion côté intervenant | Ajoutés |
| 7 | Impossible d'annuler une demande | Statut `annule` + transaction |
| 8 | Erreurs techniques affichées | `EtatErreur`, phrases claires |
| 9 | Prénom « Yasmine » et photo fixes | Prénom réel, initiale |
| 10 | Plantage sur une catégorie/statut inconnus | Lecture tolérante |
| 11 | Sauvegarde adb, HTTP, signature debug | Manifeste et Gradle durcis |
| 12 | Fichiers inutiles (`.bak`, écran provisoire) | Supprimés |
| 13 | Nom de médicament sur l'écran verrouillé | Notification privée |
| 14 | F5 ouvrait l'extension CMake | `.vscode/launch.json` |

---

## 10. Tests

| Fichier | Ce qu'il vérifie |
| --- | --- |
| `test/widget_test.dart` | L'application démarre sur la connexion |
| `test/connexion_test.dart` | Saisie et validation du numéro (Wala) |
| `test/parcours_compte_test.dart` | Code SMS, choix du profil, redirection (Wala) |
| `test/sante_test.dart` | Calcul des rappels, verrou du consentement (Lina) |
| `test/session_test.dart` | Protection des pages par rôle (nouveau) |
| `test/assistant_test.dart` | Analyse hors ligne : français, derja, arabe, budget |
| `test/detection_chute_test.dart` | Vraie chute, téléphone posé, personne qui se relève, chute libre sans choc |

---

## 11. Installation, configuration et vérification

```bash
git clone https://github.com/Amina-ghorbel/SANAD.git
cd SANAD
git checkout amina-assistant-ia   # tant qu'elle n'est pas fusionnée dans main
flutter pub get
flutter analyze
flutter test
flutter run
```

**Configuration Firebase (projet `sanad-eb7da`, compte propriétaire supcare806) :**
1. Authentication → Téléphone : activer et ajouter des **numéros de test**.
2. Firestore → Règles : publier `firestore.rules`.
3. AI Logic → Gemini Developer API : activé.
4. App Check : enregistrer le **jeton de débogage** affiché par `flutter run`.
5. Vérification des intervenants et médecins : `estVerifie: true` à la main.

**APK :** `flutter build apk --release` → `build/app/outputs/flutter-apk/app-release.apk`.

**À faire avant la soutenance (rien de ceci n'a encore été vérifié) :**
- [ ] `flutter pub get` puis `flutter analyze` sans erreur
- [ ] `flutter test` : tous les tests passent
- [ ] Règles publiées et testées dans le Rules Playground
- [ ] Parcours complet sur deux émulateurs (personne aidée + intervenant)
- [ ] Assistant IA : pastille « IA Gemini » (sinon, jeton App Check)
- [ ] `git push -u origin amina-assistant-ia`, relecture, fusion dans `main`
- [ ] Nouvelle analyse MobSF sur l'APK final

---

## 12. Limites et pistes

| Sujet | État | Piste |
| --- | --- | --- |
| Notifications push aux intervenants | Absentes | Cloud Functions + FCM (forfait Blaze) |
| Détection de chute en arrière-plan | Application ouverte seulement | Service Android au premier plan |
| Dictée en arabe | Français seulement (`fr_FR`) | Choix de langue de dictée |
| minSdk 29 | Non appliqué | Décision d'équipe |
| Identifiant `com.example.sanad_application` | Inchangé | Nouveau nom + réenregistrement Firebase |
| Refonte visuelle fine | Non faite (rendu non visible par l'assistant) | Revue écran par écran sur captures |
| Scan d'ordonnance, position en direct | Proposés | ML Kit, partage de position pendant la mission |

---

*Rappel du cours : la fiche du module interdit que l'IA écrive l'application à la place
des étudiants. Chaque membre doit relire et comprendre les changements de son module
avant la soutenance ; ce document et `docs/AUDIT.md` servent de guide.*
