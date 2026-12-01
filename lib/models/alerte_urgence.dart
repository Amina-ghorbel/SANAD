import 'package:cloud_firestore/cloud_firestore.dart';

/// Classe AlerteUrgence du diagramme de classes.
/// Enregistrée dans la collection « alertes » APRÈS l'envoi du SMS
/// (pour ne jamais retarder le SMS : séquence 2).
class AlerteUrgence {
  const AlerteUrgence({
    required this.demandeurId,
    required this.smsEnvoyes,
    this.position,
  });

  final String demandeurId;

  /// Position au moment de l'alerte (null si le GPS n'a pas répondu à temps).
  final GeoPoint? position;

  /// Nombre de contacts à qui le SMS a été préparé.
  final int smsEnvoyes;

  Map<String, dynamic> versFirestore() => {
        'demandeurId': demandeurId,
        'dateHeure': FieldValue.serverTimestamp(),
        'position': position,
        'smsEnvoyes': smsEnvoyes,
      };
}
