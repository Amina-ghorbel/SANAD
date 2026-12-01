import 'package:cloud_firestore/cloud_firestore.dart';

class MessageChat {
  const MessageChat({
    this.id,
    required this.contenu,
    required this.expediteurId,
    this.dateEnvoi,
  });

  final String? id;
  final String contenu;
  final String expediteurId;

  final DateTime? dateEnvoi;

  Map<String, dynamic> versFirestore() => {
        'contenu': contenu,
        'expediteurId': expediteurId,
        'dateEnvoi': FieldValue.serverTimestamp(),
      };

  factory MessageChat.depuisFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    return MessageChat(
      id: doc.id,
      contenu: d['contenu'] as String? ?? '',
      expediteurId: d['expediteurId'] as String? ?? '',
      dateEnvoi: (d['dateEnvoi'] as Timestamp?)?.toDate(),
    );
  }
}
