import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/contact_urgence.dart';
import '../models/utilisateur.dart';

/// Tout l'accès à « utilisateurs/{uid} » et à sa sous-collection
/// « contactsUrgence » (lue ensuite par l'alerte d'urgence).
class UtilisateurService {
  UtilisateurService({FirebaseFirestore? db}) : _dbInjectee = db;

  final FirebaseFirestore? _dbInjectee;

  FirebaseFirestore get _db => _dbInjectee ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _utilisateur(String uid) =>
      _db.collection('utilisateurs').doc(uid);

  CollectionReference<Map<String, dynamic>> _contacts(String uid) =>
      _utilisateur(uid).collection('contactsUrgence');

  // ------------------------------------------------------------------ profil

  /// null = première connexion (ou profil sans rôle) : il faut le compléter.
  /// En cas de panne réseau, une ERREUR est levée (et non null), pour ne
  /// jamais proposer une nouvelle inscription à quelqu'un déjà inscrit.
  Future<Utilisateur?> lire(String uid) async {
    final doc = await _utilisateur(uid).get().timeout(const Duration(seconds: 10));
    return Utilisateur.depuisDonnees(uid, doc.data());
  }

  Stream<Utilisateur?> suivre(String uid) => _utilisateur(uid)
      .snapshots()
      .map((doc) => Utilisateur.depuisDonnees(uid, doc.data()));

  /// Crée le profil à la première connexion et renvoie le profil enregistré.
  /// La transaction garantit qu'un rôle déjà choisi n'est JAMAIS remplacé.
  /// merge: true conserve les champs déjà présents (pièce d'identité, position…).
  Future<Utilisateur> creer(Utilisateur nouveau) {
    final ref = _utilisateur(nouveau.uid);
    return _db.runTransaction<Utilisateur>((tx) async {
      final existant = Utilisateur.depuisDonnees(
          nouveau.uid, (await tx.get(ref)).data());
      if (existant != null) return existant;
      tx.set(ref, nouveau.versFirestore(), SetOptions(merge: true));
      return nouveau;
    });
  }

  /// set + merge : fonctionne aussi si le document n'existe pas encore.
  Future<void> modifierNom(String uid, String nom) =>
      _utilisateur(uid).set({'nom': nom}, SetOptions(merge: true));

  /// Active ou désactive la détection automatique de chute.
  Future<void> modifierDetectionChute(String uid, bool actif) =>
      _utilisateur(uid).set({'detectionChute': actif}, SetOptions(merge: true));

  // ------------------------------------------------------ contacts d'urgence

  /// Les contacts en temps réel, par ordre alphabétique.
  Stream<List<ContactUrgence>> contacts(String uid) =>
      _contacts(uid).snapshots().map((r) => r.docs
          .map(ContactUrgence.depuisFirestore)
          .toList()
        ..sort((a, b) => a.nom.toLowerCase().compareTo(b.nom.toLowerCase())));

  /// Ajoute le contact (id null) ou modifie le contact existant.
  Future<void> enregistrerContact(String uid, ContactUrgence contact) =>
      contact.id == null
          ? _contacts(uid).add(contact.versFirestore())
          : _contacts(uid).doc(contact.id).update(contact.versFirestore());

  Future<void> supprimerContact(String uid, String contactId) =>
      _contacts(uid).doc(contactId).delete();
}
