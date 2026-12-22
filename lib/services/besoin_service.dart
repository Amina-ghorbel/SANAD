import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/besoin.dart';

/// Tout l'accès à la collection Firestore « besoins » est regroupé ici.
/// Les écrans n'appellent jamais Firestore directement : ils passent par ce service.
class BesoinService {
  BesoinService({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _besoins => _db.collection('besoins');

  /// 1. DÉCLARER : ajoute un document et renvoie son identifiant.
  Future<String> declarer(Besoin besoin) async {
    final ref = await _besoins.add(besoin.versFirestore());
    return ref.id;
  }

  /// 2. SUIVRE EN TEMPS RÉEL : snapshots() renvoie un Stream.
  /// À chaque modification du document dans Firestore, un nouveau Besoin arrive
  /// dans le Stream et l'écran (StreamBuilder) se redessine tout seul.
  Stream<Besoin> suivre(String id) =>
      _besoins.doc(id).snapshots().map(Besoin.depuisFirestore);

  /// Les demandes d'une personne, de la plus récente à la plus ancienne.
  /// (Le tri est fait dans l'application pour éviter de créer un index Firestore.)
  Stream<List<Besoin>> mesDemandes(String demandeurId) => _besoins
      .where('demandeurId', isEqualTo: demandeurId)
      .snapshots()
      .map((resultat) => resultat.docs.map(Besoin.depuisFirestore).toList()
        ..sort((a, b) => (b.dateCreation ?? DateTime.now())
            .compareTo(a.dateCreation ?? DateTime.now())));

  /// Les demandes que personne n'a encore acceptées (écran de l'intervenant).
  /// Plus tard : filtrer aussi par distance (geolocator).
  Stream<List<Besoin>> besoinsEnAttente() => _besoins
      .where('statut', isEqualTo: StatutBesoin.enAttente.name)
      .snapshots()
      .map((resultat) => resultat.docs.map(Besoin.depuisFirestore).toList());

  /// 3. ACCEPTER : transaction Firestore = lecture + écriture « tout ou rien ».
  ///
  /// Si deux intervenants appuient sur « Accepter » en même temps, Firestore
  /// rejoue la transaction : le second relit le statut, voit qu'il n'est plus
  /// « enAttente » et reçoit false. C'est la règle « un seul intervenant par
  /// demande » du diagramme de classes et de la séquence 1.
  Future<bool> accepter(String id, String intervenantId) {
    final ref = _besoins.doc(id);
    return _db.runTransaction<bool>((tx) async {
      final snap = await tx.get(ref);
      final statutActuel = snap.data()?['statut'];
      if (!snap.exists || statutActuel != StatutBesoin.enAttente.name) {
        return false; // déjà prise par quelqu'un d'autre
      }
      tx.update(ref, {
        'statut': StatutBesoin.accepte.name,
        'intervenantId': intervenantId,
      });
      return true;
    });
  }

  /// La personne annule sa demande, SEULEMENT tant que personne ne l'a acceptée
  /// (transaction : si un intervenant accepte au même moment, l'annulation
  /// échoue proprement). Renvoie false si c'est trop tard.
  Future<bool> annuler(String id) {
    final ref = _besoins.doc(id);
    return _db.runTransaction<bool>((tx) async {
      final snap = await tx.get(ref);
      if (snap.data()?['statut'] != StatutBesoin.enAttente.name) return false;
      tx.update(ref, {'statut': StatutBesoin.annule.name});
      return true;
    });
  }

  /// L'intervenant fait avancer la mission (en cours, terminée).
  Future<void> changerStatut(String id, StatutBesoin statut) =>
      _besoins.doc(id).update({'statut': statut.name});
}
