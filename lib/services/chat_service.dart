import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/message_chat.dart';

class ChatService {
  ChatService({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _messages(String besoinId) =>
      _db.collection('besoins').doc(besoinId).collection('messages');

  Stream<List<MessageChat>> messages(String besoinId) => _messages(besoinId)
      .orderBy('dateEnvoi', descending: true)
      .snapshots()
      .map((r) => r.docs.map(MessageChat.depuisFirestore).toList());

  Future<void> envoyer(String besoinId, String expediteurId, String contenu) async {
    final texte = contenu.trim();
    if (texte.isEmpty) return;
    await _messages(besoinId).add(
      MessageChat(contenu: texte, expediteurId: expediteurId).versFirestore(),
    );
  }
}
