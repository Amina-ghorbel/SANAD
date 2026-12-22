// Ameni · Espace intervenant · service Firebase.
// Respecte le contrat de données : besoins/{id}, avis/{id}, utilisateurs/{uid}.
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

import 'besoin_service.dart';
import 'session_courante.dart';

/// Vue légère d'un document `besoins/{id}` (le modèle partagé Besoin n'est pas modifié).
class BesoinVue {
  final String id;
  final String categorie;
  final String description;
  final String demandeurId;
  final double? budget;
  final bool estBenevole;
  final bool estUrgent;
  final String statut; // enAttente | accepte | enCours | termine
  final String? intervenantId;
  final GeoPoint? lieu;
  final double? ticketMontant;
  final bool aTicket;
  final double? distanceKm; // calculée côté client

  const BesoinVue({
    required this.id,
    required this.categorie,
    required this.description,
    required this.demandeurId,
    required this.estBenevole,
    required this.statut,
    this.estUrgent = false,
    this.budget,
    this.intervenantId,
    this.lieu,
    this.ticketMontant,
    this.aTicket = false,
    this.distanceKm,
  });

  factory BesoinVue.fromDoc(DocumentSnapshot<Map<String, dynamic>> d,
      {double? distanceKm}) {
    final m = d.data() ?? {};
    return BesoinVue(
      id: d.id,
      categorie: (m['categorie'] ?? '') as String,
      description: (m['description'] ?? '') as String,
      demandeurId: (m['demandeurId'] ?? '') as String,
      budget: (m['budget'] as num?)?.toDouble(),
      estBenevole: (m['estBenevole'] ?? false) as bool,
      estUrgent: (m['estUrgent'] ?? false) as bool,
      statut: (m['statut'] ?? 'enAttente') as String,
      intervenantId: m['intervenantId'] as String?,
      lieu: m['lieu'] as GeoPoint?,
      ticketMontant: (m['ticketMontant'] as num?)?.toDouble(),
      aTicket: m['ticketBase64'] != null || m['ticketUrl'] != null,
      distanceKm: distanceKm,
    );
  }
}

/// Levée quand un autre intervenant a déjà accepté la demande.
class DemandeDejaPriseException implements Exception {
  @override
  String toString() => 'Cette demande a déjà été acceptée par un autre intervenant.';
}

class MissionService {
  MissionService({FirebaseFirestore? db, BesoinService? besoins, String? uid})
      : _db = db ?? FirebaseFirestore.instance,
        _besoinService = besoins ?? BesoinService(),
        uid = uid ?? SessionCourante.instance.uid ?? '';

  final FirebaseFirestore _db;
  final BesoinService _besoinService;

  /// Intervenant connecté (lu dans SessionCourante, injectable dans les tests).
  final String uid;

  CollectionReference<Map<String, dynamic>> get _besoins =>
      _db.collection('besoins');

  // ------------------------------------------------------ besoins près de vous
  /// Besoins `enAttente` avec leur distance (km) calculée côté client.
  /// Tri : urgents d'abord, puis du plus proche au plus loin. Les besoins sans
  /// `lieu` restent visibles (distance inconnue) en fin de liste.
  /// Le filtre par rayon est appliqué par l'écran avec [filtrerParRayon], pour
  /// ne pas recréer l'abonnement Firestore à chaque mouvement du curseur.
  Stream<List<BesoinVue>> besoinsProches({required Position? position}) {
    return _besoins
        .where('statut', isEqualTo: 'enAttente')
        .snapshots()
        .map((snap) {
      final liste = <BesoinVue>[];
      for (final d in snap.docs) {
        final lieu = d.data()['lieu'] as GeoPoint?;
        double? km;
        if (position != null && lieu != null) {
          km = Geolocator.distanceBetween(position.latitude,
                  position.longitude, lieu.latitude, lieu.longitude) /
              1000;
        }
        liste.add(BesoinVue.fromDoc(d, distanceKm: km));
      }
      liste.sort((a, b) {
        if (a.estUrgent != b.estUrgent) return a.estUrgent ? -1 : 1;
        return (a.distanceKm ?? 1e9).compareTo(b.distanceKm ?? 1e9);
      });
      return liste;
    });
  }

  /// Garde les besoins dans le rayon (ceux sans distance connue restent).
  static List<BesoinVue> filtrerParRayon(List<BesoinVue> l, double rayonKm) =>
      l.where((b) => b.distanceKm == null || b.distanceKm! <= rayonKm).toList();

  // ----------------------------------------------------------------- accepter
  /// RÈGLE CLÉ : un seul intervenant par demande.
  /// La transaction est dans BesoinService.accepter(id, intervenantId) : elle lit
  /// le statut puis écrit dans la même opération ; si la demande n'est plus
  /// « enAttente », elle renvoie false et on lève une erreur lisible.
  Future<void> accepter(String besoinId) async {
    final bool ok;
    try {
      ok = await _besoinService.accepter(besoinId, uid);
    } on FirebaseException catch (e) {
      // Les règles cachent aux intervenants une demande déjà prise.
      if (e.code == 'permission-denied') throw DemandeDejaPriseException();
      rethrow;
    }
    if (!ok) throw DemandeDejaPriseException();
  }

  // ----------------------------------------------------------- mes missions
  Stream<List<BesoinVue>> mesMissions() => _besoins
      .where('intervenantId', isEqualTo: uid)
      .snapshots()
      .map((s) {
        final l = s.docs.map((d) => BesoinVue.fromDoc(d)).toList();
        // En cours d'abord, terminées à la fin.
        const ordre = {'enCours': 0, 'accepte': 1, 'termine': 2};
        l.sort((a, b) =>
            (ordre[a.statut] ?? 3).compareTo(ordre[b.statut] ?? 3));
        return l;
      });

  Stream<BesoinVue?> suivre(String besoinId) => _besoins
      .doc(besoinId)
      .snapshots()
      .map((d) => d.exists ? BesoinVue.fromDoc(d) : null);

  // ----------------------------------------------------------- changer statut
  /// Transitions autorisées : accepte → enCours → termine, par l'intervenant
  /// assigné uniquement.
  static const _suivant = {'accepte': 'enCours', 'enCours': 'termine'};

  static String? statutSuivant(String statut) => _suivant[statut];

  Future<void> changerStatut(String besoinId, String nouveau) {
    final ref = _besoins.doc(besoinId);
    return _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final data = snap.data();
      if (data == null) throw StateError('Demande introuvable.');
      if (data['intervenantId'] != uid) {
        throw StateError("Vous n'êtes pas l'intervenant de cette demande.");
      }
      if (_suivant[data['statut']] != nouveau) {
        throw StateError('Changement de statut non autorisé.');
      }
      tx.update(ref, {
        'statut': nouveau,
        if (nouveau == 'termine') 'dateFin': FieldValue.serverTimestamp(),
      });
    });
  }

  // ------------------------------------------------------------ ticket d'achat
  /// Cloud Storage exige le forfait Blaze (à décider en équipe).
  /// Mode Spark (par défaut) : la photo est réduite (800 px, qualité 50) et
  /// stockée en base64 dans le document (limite Firestore 1 Mo).
  /// Pour passer à Storage : brancher firebase_storage ici et écrire
  /// `ticketUrl` au lieu de `ticketBase64` (les écrans n'ont pas à changer).
  Future<XFile?> prendrePhotoTicket({bool galerie = false}) =>
      ImagePicker().pickImage(
        source: galerie ? ImageSource.gallery : ImageSource.camera,
        maxWidth: 800,
        imageQuality: 50,
      );

  Future<void> enregistrerTicket({
    required String besoinId,
    required double montant,
    XFile? photo,
  }) async {
    final maj = <String, dynamic>{
      'ticketMontant': montant,
      'ticketDate': FieldValue.serverTimestamp(),
    };
    if (photo != null) {
      final octets = await photo.readAsBytes();
      if (octets.length > 700 * 1024) {
        throw StateError('Photo trop lourde, reprenez-la de plus loin.');
      }
      maj['ticketBase64'] = base64Encode(octets);
    }
    await _besoins.doc(besoinId).update(maj);
  }

  Future<String?> ticketBase64(String besoinId) async {
    final d = await _besoins.doc(besoinId).get();
    return d.data()?['ticketBase64'] as String?;
  }

  // ------------------------------------------------------------------- profil
  Stream<DocumentSnapshot<Map<String, dynamic>>> profil() =>
      _db.collection('utilisateurs').doc(uid).snapshots();

  /// Note moyenne calculée depuis `avis` (intervenantId == uid).
  Stream<({double? moyenne, int nombre})> noteMoyenne() => _db
      .collection('avis')
      .where('intervenantId', isEqualTo: uid)
      .snapshots()
      .map((s) {
        if (s.docs.isEmpty) return (moyenne: null, nombre: 0);
        final somme = s.docs
            .map((d) => (d.data()['note'] as num).toDouble())
            .reduce((a, b) => a + b);
        return (moyenne: somme / s.docs.length, nombre: s.docs.length);
      });

  /// Dépose la pièce d'identité ; `estVerifie` reste false jusqu'à validation
  /// par un administrateur (jamais modifiable depuis l'application).
  ///
  /// SÉCURITÉ : la photo est rangée dans utilisateurs/{uid}/prive/identite,
  /// lisible par son propriétaire seulement (règles Firestore). Le profil
  /// public ne garde qu'un indicateur « déposée ».
  Future<void> soumettrePieceIdentite(XFile photo) async {
    final octets = await photo.readAsBytes();
    if (octets.length > 700 * 1024) {
      throw StateError('Photo trop lourde, reprenez-la de plus loin.');
    }
    final profil = _db.collection('utilisateurs').doc(uid);
    final lot = _db.batch()
      ..set(profil.collection('prive').doc('identite'), {
        'photoBase64': base64Encode(octets),
        'date': FieldValue.serverTimestamp(),
      })
      ..set(profil, {
        'pieceIdentiteDeposee': true,
        'pieceIdentiteDate': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    await lot.commit();
  }

  Future<void> majPosition(Position p) => _db
      .collection('utilisateurs')
      .doc(uid)
      .set({'position': GeoPoint(p.latitude, p.longitude)},
          SetOptions(merge: true));
}
