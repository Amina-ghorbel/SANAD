import 'package:cloud_firestore/cloud_firestore.dart';

/// Classe ContactUrgence du diagramme de classes : un proche SANS compte,
/// qui reçoit seulement le SMS d'alerte.
///
/// Stocké dans : utilisateurs/{uid}/contactsUrgence/{id}  (champs : nom, telephone)
/// (Les écrans de gestion des contacts sont dans la partie de Wala.)
class ContactUrgence {
  const ContactUrgence({this.id, required this.nom, required this.telephone});

  final String? id;
  final String nom;

  /// Numéro au format international, ex. +21698123412
  final String telephone;

  factory ContactUrgence.depuisFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    return ContactUrgence(
      id: doc.id,
      nom: d['nom'] as String? ?? 'Contact',
      telephone: (d['telephone'] as String? ?? '').replaceAll(' ', ''),
    );
  }

  Map<String, dynamic> versFirestore() => {'nom': nom, 'telephone': telephone};

  /// Initiale affichée dans la pastille ronde.
  String get initiale => nom.isEmpty ? '?' : nom.substring(0, 1).toUpperCase();
}
