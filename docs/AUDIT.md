# Audit et finalisation de SANAD

Audit du 22/12/2026 sur la branche `amina-assistant-ia` (5 modules fusionnés,
44 fichiers Dart, environ 8 500 lignes).

## Problèmes trouvés et corrections

| # | Problème | Gravité | Correction |
| --- | --- | --- | --- |
| 1 | Identifiants de démonstration (`yasmine-test`, `mehdi-test`, `leila-test`) utilisés à la place de la personne connectée dans 11 écrans et services | Bloquant | `SessionCourante` : uid et profil réels partout ; `demo.dart` supprimé |
| 2 | « Mode démo » sur l'écran de connexion : accès à toutes les interfaces sans se connecter | Bloquant (sécurité) | Supprimé |
| 3 | Aucune protection des routes : n'importe quel rôle pouvait ouvrir n'importe quelle page | Haute | `redirect` go_router par rôle, testé (`test/session_test.dart`) |
| 4 | Règles Firestore ouvertes à tous jusqu'au 31/01/2027 (rapport MobSF : clé API visible) | Critique | `firestore.rules` par rôle : tout est interdit sauf ce qui est prévu |
| 5 | Pièce d'identité de l'intervenant dans son profil, lisible par les autres | Haute | Déplacée dans `utilisateurs/{uid}/prive/identite` |
| 6 | L'intervenant ne pouvait ni ouvrir le chat ni se déconnecter | Moyenne | Bouton « Discuter avec la personne » et « Se déconnecter » |
| 7 | Impossible d'annuler une demande | Moyenne | Statut `annule`, transaction, règle dédiée |
| 8 | Messages d'erreur techniques affichés tels quels (`Erreur : [cloud_firestore/...]`) | Moyenne | `messageErreur()` et `EtatErreur` : phrases claires |
| 9 | Accueil : prénom « Yasmine » et photo fixes | Moyenne | Prénom réel, initiale |
| 10 | Données inconnues en base (`categorie`, `statut`) faisaient planter l'écran | Moyenne | Lecture tolérante (`asNameMap`) |
| 11 | `allowBackup` absent, signature debug (MobSF) | Haute | `allowBackup=false`, `usesCleartextTraffic=false`, signature release par `key.properties` |
| 12 | Fichiers inutiles (`*.bak`, écran provisoire, fichier vide) | Faible | Supprimés |
| 13 | Nom du médicament visible sur l'écran verrouillé | Moyenne | Notification privée |
| 14 | F5 dans VS Code ouvrait l'extension CMake | Faible | `.vscode/launch.json` |

## Nouvelles fonctionnalités

| Fonctionnalité | Problème résolu | Difficulté | Impact |
| --- | --- | --- | --- |
| Assistant IA (Gemini) | Remplir un formulaire est difficile ; parler suffit, même en derja | Moyenne | Fort |
| Analyse hors ligne de l'assistant | Pas de réseau ou IA indisponible | Faible | Fiabilité |
| Détection de chute (accéléromètre) | La personne ne peut plus toucher l'écran | Moyenne | Fort (sécurité) |
| Annulation d'une demande | Demande devenue inutile | Faible | Moyen |
| Chat côté intervenant | Le chat n'existait que d'un côté | Faible | Fort |

## Ce qui reste (choix d'équipe ou forfait Blaze)

- **Notifications push aux intervenants** quand un besoin est publié : demande
  Cloud Functions (forfait Blaze).
- **minSdk 29** recommandé par MobSF : exclut les téléphones d'avant 2019, à
  valider avec les associations.
- **Profils lisibles par tout utilisateur connecté** (nom, téléphone) : nécessaire
  aux écrans actuels ; à restreindre si l'on ajoute des fiches publiques séparées.
- **Détection de chute** active seulement quand l'application est ouverte.
- **Identifiant d'application** `com.example.sanad_application` : le changer
  impose de réenregistrer l'application dans Firebase.
- **Vérification des intervenants et médecins** : manuelle dans la console.

## Vérification

Le code n'a pas pu être compilé dans l'environnement de l'assistant (SDK Flutter
non téléchargeable). Les vérifications sont à faire sur le poste de l'équipe :
`flutter analyze`, `flutter test`, puis les parcours du README sur deux
émulateurs, et les règles dans le « Rules Playground » de la console Firebase.
