/// Un médecin vérifié, affiché dans l'onglet « Médecins » du patient.
/// Lu depuis : utilisateurs/{uid} (role == professionnel, estVerifie == true).
class Medecin {
  const Medecin({required this.id, required this.nom, required this.specialite});

  final String id;
  final String nom;
  final String specialite;

  String get initiale => nom.isEmpty ? '?' : nom.substring(0, 1).toUpperCase();
}

/// Un patient qui a autorisé le professionnel (consentement actif).
/// Affiché dans « Mes patients ».
class PatientAutorise {
  const PatientAutorise({
    required this.id,
    required this.nom,
    required this.telephone,
  });

  final String id;
  final String nom;
  final String telephone;

  String get initiale => nom.isEmpty ? '?' : nom.substring(0, 1).toUpperCase();
}
