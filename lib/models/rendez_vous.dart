import 'package:cloud_firestore/cloud_firestore.dart';

/// Classe RendezVous du diagramme de classes.
/// Stocké dans : dossiers/{patientId}/rendezVous/{id}
class RendezVous {
  const RendezVous({
    this.id,
    required this.dateHeure,
    required this.lieu,
    required this.motif,
  });

  final String? id;
  final DateTime dateHeure;
  final String lieu;
  final String motif;

  factory RendezVous.depuisFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    return RendezVous(
      id: doc.id,
      dateHeure: (d['dateHeure'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lieu: d['lieu'] as String? ?? '',
      motif: d['motif'] as String? ?? '',
    );
  }

  Map<String, dynamic> versFirestore() => {
        'dateHeure': Timestamp.fromDate(dateHeure),
        'lieu': lieu,
        'motif': motif,
      };
}
