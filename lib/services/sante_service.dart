import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/consentement.dart';
import '../models/rendez_vous.dart';
import '../models/traitement.dart';

/// Tout l'accès aux collections « dossiers » (traitements, rendez-vous)
/// et « consentements ».
///
/// RÈGLE CLÉ : aucun accès médical sans consentement actif du patient.
/// Le verrou [_exigerConsentement] est dans le service : aucun écran
/// ne peut le contourner.
class SanteService {
  SanteService({FirebaseFirestore? db}) : _dbInjectee = db;

  final FirebaseFirestore? _dbInjectee;

  // Lu seulement au moment de s'en servir : créer le service ne touche pas Firebase.
  FirebaseFirestore get _db => _dbInjectee ?? FirebaseFirestore.instance;

  // --------------------------------------------------------------- références

  /// Un seul consentement par couple patient / médecin : l'identifiant composé
  /// « {patientId}_{proId} » porte l'association du diagramme UML.
  DocumentReference<Map<String, dynamic>> _consentement(
          String patientId, String proId) =>
      _db.collection('consentements').doc('${patientId}_$proId');

  DocumentReference<Map<String, dynamic>> _dossier(String patientId) =>
      _db.collection('dossiers').doc(patientId);

  CollectionReference<Map<String, dynamic>> _traitements(String patientId) =>
      _dossier(patientId).collection('traitements');

  CollectionReference<Map<String, dynamic>> _rendezVous(String patientId) =>
      _dossier(patientId).collection('rendezVous');

  // -------------------------------------------------------------- consentement

  /// Le patient autorise un médecin à voir son dossier.
  /// (Appelée par l'interrupteur « Médecins autorisés » du profil de Wala.)
  Future<void> accorderConsentement(String patientId, String proId) {
    return _consentement(patientId, proId).set({
      'patientId': patientId,
      'proId': proId,
      'dateAccord': FieldValue.serverTimestamp(),
      'estActif': true,
    });
  }

  /// Ne supprime pas le document : estActif passe à false (trace conservée).
  Future<void> revoquerConsentement(String patientId, String proId) =>
      _consentement(patientId, proId).update({'estActif': false});

  Future<bool> aConsentement(String patientId, String proId) async {
    final doc = await _consentement(patientId, proId).get();
    return doc.exists && doc.data()?['estActif'] == true;
  }

  /// Même vérification, mais en temps réel : si le patient retire son accord
  /// pendant que le médecin regarde le dossier, l'écran se verrouille tout seul.
  Stream<bool> suivreConsentement(String patientId, String proId) =>
      _consentement(patientId, proId)
          .snapshots()
          .map((doc) => doc.exists && doc.data()?['estActif'] == true);

  /// Verrou appelé avant toute écriture d'un professionnel.
  Future<void> _exigerConsentement(String patientId, String? proId) async {
    if (proId == null) return; // c'est le patient lui-même
    if (!await aConsentement(patientId, proId)) {
      throw Exception('Accès refusé : pas de consentement actif.');
    }
  }

  /// Ids des médecins que ce patient autorise actuellement.
  Stream<Set<String>> medecinsAutorises(String patientId) => _db
      .collection('consentements')
      .where('patientId', isEqualTo: patientId)
      .where('estActif', isEqualTo: true)
      .snapshots()
      .map((r) => r.docs.map((d) => d.data()['proId'] as String).toSet());

  /// Les médecins vérifiés, par ordre alphabétique (onglet « Médecins »).
  Stream<List<Medecin>> medecinsVerifies() => _db
      .collection('utilisateurs')
      .where('role', isEqualTo: 'professionnel')
      .where('estVerifie', isEqualTo: true)
      .snapshots()
      .map((r) => r.docs
          .map((d) => Medecin(
                id: d.id,
                nom: d.data()['nom'] as String? ?? 'Médecin',
                specialite: d.data()['specialite'] as String? ?? '',
              ))
          .toList()
        ..sort((a, b) => a.nom.toLowerCase().compareTo(b.nom.toLowerCase())));

  // ------------------------------------------------- côté professionnel de santé

  /// Les patients qui ont un consentement ACTIF pour ce professionnel,
  /// avec leur nom lu dans utilisateurs/{patientId}.
  Stream<List<PatientAutorise>> mesPatients(String proId) => _db
          .collection('consentements')
          .where('proId', isEqualTo: proId)
          .where('estActif', isEqualTo: true)
          .snapshots()
          .asyncMap((r) async {
        final patients = <PatientAutorise>[];
        for (final c in r.docs) {
          final patientId = c.data()['patientId'] as String;
          final u = await _db.collection('utilisateurs').doc(patientId).get();
          patients.add(PatientAutorise(
            id: patientId,
            nom: u.data()?['nom'] as String? ?? 'Patient',
            telephone: u.data()?['telephone'] as String? ?? '',
          ));
        }
        patients.sort((a, b) => a.nom.toLowerCase().compareTo(b.nom.toLowerCase()));
        return patients;
      });

  /// Nom affiché d'un utilisateur (« Patient » si introuvable).
  Future<String> nomDe(String uid) async {
    final doc = await _db.collection('utilisateurs').doc(uid).get();
    final nom = doc.data()?['nom'] as String?;
    return (nom == null || nom.isEmpty) ? 'Patient' : nom;
  }

  /// Date de la dernière modification du dossier (null si jamais modifié).
  Stream<DateTime?> derniereMiseAJour(String patientId) =>
      _dossier(patientId).snapshots().map(
          (doc) => (doc.data()?['derniereMiseAJour'] as Timestamp?)?.toDate());

  // --------------------------------------------------------------- traitements

  /// Les traitements en temps réel, du plus récent au plus ancien.
  Stream<List<Traitement>> traitements(String patientId) => _traitements(patientId)
      .orderBy('dateDebut', descending: true)
      .snapshots()
      .map((r) => r.docs.map(Traitement.depuisFirestore).toList());

  /// [proId] = null quand c'est le patient lui-même qui ajoute.
  Future<void> ajouterTraitement(
    String patientId,
    Traitement traitement, {
    String? proId,
  }) async {
    await _exigerConsentement(patientId, proId);
    await _traitements(patientId).add(traitement.versFirestore());
    await _marquerMiseAJour(patientId);
  }

  Future<void> supprimerTraitement(
    String patientId,
    String traitementId, {
    String? proId,
  }) async {
    await _exigerConsentement(patientId, proId);
    await _traitements(patientId).doc(traitementId).delete();
    await _marquerMiseAJour(patientId);
  }

  // --------------------------------------------------------------- rendez-vous

  /// Les rendez-vous en temps réel, du plus proche au plus lointain.
  Stream<List<RendezVous>> rendezVous(String patientId) => _rendezVous(patientId)
      .orderBy('dateHeure')
      .snapshots()
      .map((r) => r.docs.map(RendezVous.depuisFirestore).toList());

  Future<void> ajouterRendezVous(
    String patientId,
    RendezVous rdv, {
    String? proId,
  }) async {
    await _exigerConsentement(patientId, proId);
    await _rendezVous(patientId).add(rdv.versFirestore());
    await _marquerMiseAJour(patientId);
  }

  Future<void> supprimerRendezVous(
    String patientId,
    String rdvId, {
    String? proId,
  }) async {
    await _exigerConsentement(patientId, proId);
    await _rendezVous(patientId).doc(rdvId).delete();
    await _marquerMiseAJour(patientId);
  }

  Future<void> _marquerMiseAJour(String patientId) => _dossier(patientId)
      .set({'derniereMiseAJour': FieldValue.serverTimestamp()}, SetOptions(merge: true));
}
