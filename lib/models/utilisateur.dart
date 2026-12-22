import 'package:cloud_firestore/cloud_firestore.dart';

/// Les 3 profils de SANAD. Le nom de chaque valeur (`personne`, `intervenant`,
/// `professionnel`) est exactement ce qui est stocké dans le champ « role ».
enum Role {
  personne('Personne aidée', 'J\'ai besoin d\'aide au quotidien', '/accueil'),
  intervenant('Intervenant', 'Je veux aider près de chez moi', '/besoins'),
  professionnel('Professionnel de santé', 'Je suis mes patients', '/patients');

  const Role(this.libelle, this.explication, this.accueil);

  final String libelle;
  final String explication;

  /// Première page affichée après la connexion (redirection selon le rôle).
  final String accueil;

  /// Les intervenants et les professionnels doivent être vérifiés.
  bool get aVerifier => this != Role.personne;

  /// null si le texte stocké ne correspond à aucun rôle.
  static Role? depuisTexte(Object? texte) => Role.values.asNameMap()[texte];
}

/// Classe Utilisateur du diagramme de classes.
/// Stockée dans : utilisateurs/{uid}
class Utilisateur {
  const Utilisateur({
    required this.uid,
    required this.nom,
    required this.telephone,
    required this.role,
    this.specialite,
    this.estVerifie = false,
    this.dateInscription,
    this.detectionChute = true,
  });

  final String uid;
  final String nom;
  final String telephone;
  final Role role;

  /// Professionnel de santé uniquement.
  final String? specialite;

  /// Intervenant et professionnel : validé par un administrateur,
  /// jamais depuis l'application.
  final bool estVerifie;
  final DateTime? dateInscription;

  /// Personne aidée : détection automatique de chute (activée par défaut).
  final bool detectionChute;

  /// null si le document n'existe pas ou n'a pas encore de rôle : le profil
  /// reste alors à compléter.
  static Utilisateur? depuisDonnees(String uid, Map<String, dynamic>? d) {
    final role = Role.depuisTexte(d?['role']);
    if (d == null || role == null) return null;
    return Utilisateur(
      uid: uid,
      nom: d['nom'] as String? ?? '',
      telephone: d['telephone'] as String? ?? '',
      role: role,
      specialite: d['specialite'] as String?,
      estVerifie: d['estVerifie'] as bool? ?? false,
      dateInscription: (d['dateInscription'] as Timestamp?)?.toDate(),
      detectionChute: d['detectionChute'] as bool? ?? true,
    );
  }

  /// Le document écrit à l'INSCRIPTION. Les champs propres à un rôle ne sont
  /// ajoutés que pour ce rôle (contrat de données).
  Map<String, dynamic> versFirestore() => {
        'nom': nom,
        'telephone': telephone,
        'role': role.name,
        'dateInscription': FieldValue.serverTimestamp(),
        if (role.aVerifier) 'estVerifie': false,
        if (role == Role.professionnel) 'specialite': specialite ?? '',
      };

  String get initiale => nom.isEmpty ? '?' : nom.substring(0, 1).toUpperCase();
}
