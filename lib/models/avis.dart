import 'package:cloud_firestore/cloud_firestore.dart';

class Avis {
  const Avis({
    required this.besoinId,
    required this.intervenantId,
    required this.note,
    this.commentaire = '',
    this.date,
  });

  final String besoinId;
  final String intervenantId;

  final int note;
  final String commentaire;
  final DateTime? date;

  Map<String, dynamic> versFirestore() => {
        'besoinId': besoinId,
        'intervenantId': intervenantId,
        'note': note,
        'commentaire': commentaire,
        'date': FieldValue.serverTimestamp(),
      };

  factory Avis.depuisFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    return Avis(
      besoinId: d['besoinId'] as String? ?? '',
      intervenantId: d['intervenantId'] as String? ?? '',
      note: (d['note'] as num?)?.toInt() ?? 0,
      commentaire: d['commentaire'] as String? ?? '',
      date: (d['date'] as Timestamp?)?.toDate(),
    );
  }
}
