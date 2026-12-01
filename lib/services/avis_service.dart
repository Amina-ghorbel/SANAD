import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/avis.dart';
import '../models/besoin.dart';

class AvisService {
  AvisService({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _avis => _db.collection('avis');

  Future<bool> dejaEvalue(String besoinId) async =>
      (await _avis.doc(besoinId).get()).exists;

  Future<bool> evaluer(Avis avis) {
    final besoin = _db.collection('besoins').doc(avis.besoinId);
    final cible = _avis.doc(avis.besoinId);
    return _db.runTransaction<bool>((tx) async {
      final snap = await tx.get(besoin);
      final termine = snap.data()?['statut'] == StatutBesoin.termine.name;
      if (!snap.exists || !termine || avis.note < 1 || avis.note > 5) {
        return false;
      }
      tx.set(cible, avis.versFirestore());
      return true;
    });
  }

  Stream<double?> noteMoyenne(String intervenantId) => _avis
      .where('intervenantId', isEqualTo: intervenantId)
      .snapshots()
      .map((r) {
        if (r.docs.isEmpty) return null;
        final somme = r.docs
            .map((d) => (d.data()['note'] as num?)?.toDouble() ?? 0)
            .reduce((a, b) => a + b);
        return somme / r.docs.length;
      });
}
