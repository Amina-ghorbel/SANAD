import 'package:cloud_firestore/cloud_firestore.dart';

/// Classe Traitement du diagramme de classes.
/// Stocké dans : dossiers/{patientId}/traitements/{id}
class Traitement {
  const Traitement({
    this.id,
    required this.medicament,
    required this.posologie,
    this.heuresRappel = const [],
    required this.dateDebut,
    this.dateFin,
  });

  final String? id;
  final String medicament;

  /// Ex. « 1 comprimé · 3 fois/jour »
  final String posologie;

  /// Heures de prise au format « HH:mm », ex. ['08:00', '14:00'].
  /// Une notification quotidienne est programmée pour chaque heure.
  final List<String> heuresRappel;
  final DateTime dateDebut;

  /// null = traitement sans date de fin.
  final DateTime? dateFin;

  factory Traitement.depuisFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    return Traitement(
      id: doc.id,
      medicament: d['medicament'] as String? ?? '',
      posologie: d['posologie'] as String? ?? '',
      heuresRappel: List<String>.from(d['heuresRappel'] as List? ?? const []),
      dateDebut: (d['dateDebut'] as Timestamp?)?.toDate() ?? DateTime.now(),
      dateFin: (d['dateFin'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> versFirestore() => {
        'medicament': medicament,
        'posologie': posologie,
        'heuresRappel': heuresRappel,
        'dateDebut': Timestamp.fromDate(dateDebut),
        'dateFin': dateFin == null ? null : Timestamp.fromDate(dateFin!),
      };
}
