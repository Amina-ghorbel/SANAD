# Sécurité de SANAD

## Qui peut faire quoi (firestore.rules)

| Collection | Lire | Écrire |
| --- | --- | --- |
| `utilisateurs/{uid}` | toute personne connectée | soi-même ; jamais `role` ni `estVerifie` |
| `…/contactsUrgence`, `…/prive` | soi-même | soi-même |
| `besoins` | demandeur, intervenant assigné, intervenants si `enAttente` | créer pour soi ; accepter (un seul) ; faire avancer sa mission ; annuler la sienne si `enAttente` |
| `besoins/{id}/messages` | les 2 participants | les 2 participants, à leur nom, 1 000 caractères max |
| `avis/{besoinId}` | connecté | le demandeur, mission terminée, note 1 à 5, une seule fois |
| `alertes` | son auteur | créer pour soi |
| `consentements/{patient}_{pro}` | le patient et le professionnel | le patient seulement |
| `dossiers/{patientId}/**` | le patient, ou un professionnel avec consentement actif | idem |

Tout le reste est refusé. Aucune suppression n'est autorisée depuis
l'application, sauf les contacts d'urgence et les éléments du dossier.

## Vérifier les règles

Console Firebase → Firestore → Règles → **Rules Playground** :

1. `get /besoins/<id>` avec un uid qui n'est ni demandeur ni intervenant → refusé.
2. `update /besoins/<id>` avec `statut: "termine"` depuis `enAttente` → refusé.
3. `get /dossiers/<patient>/traitements/<id>` par un professionnel sans
   consentement → refusé.

## Correspondance avec le rapport MobSF

| Constat MobSF | Traitement |
| --- | --- |
| Certificat de debug | Signature release (`android/key.properties`) |
| `allowBackup` absent | `android:allowBackup="false"` |
| Clé API Firebase visible | Règles par rôle + App Check |
| minSdk 24 | Choix à valider (voir AUDIT.md) |
| Rappels de santé lisibles écran verrouillé | Notification privée (`NotificationVisibility.private`) |
