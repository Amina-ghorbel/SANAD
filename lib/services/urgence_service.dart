import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/alerte_urgence.dart';
import '../models/contact_urgence.dart';
import 'localisation_service.dart';

/// Toute la logique de l'alerte d'urgence (séquence 2 du diagramme UML) :
///   1. lire les contacts d'urgence   2. composer le message avec la position
///   3. envoyer le SMS                4. enregistrer l'alerte (après l'envoi)
class UrgenceService {
  UrgenceService({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  /// 1. Les contacts d'urgence de la personne.
  ///
  /// Firestore garde une copie locale des données : si les contacts ont déjà
  /// été chargés une fois, ils sont lus même SANS Internet. Le délai de 4 s
  /// évite de bloquer l'alerte si le réseau est très lent.
  Future<List<ContactUrgence>> lireContacts(String uid) async {
    final ref = _db.collection('utilisateurs').doc(uid).collection('contactsUrgence');
    QuerySnapshot<Map<String, dynamic>> resultat;
    try {
      resultat = await ref.get().timeout(const Duration(seconds: 4));
    } catch (_) {
      resultat = await ref.get(const GetOptions(source: Source.cache)); // copie locale
    }
    return resultat.docs
        .map(ContactUrgence.depuisFirestore)
        .where((c) => c.telephone.isNotEmpty)
        .toList();
  }

  /// 2. Le texte du SMS, avec un lien Google Maps si la position est connue.
  String composerMessage({required String prenom, Position? position}) {
    final ou = position == null
        ? 'Position GPS indisponible.'
        : 'Ma position : ${LocalisationService.lienCarte(position.latitude, position.longitude)}';
    return 'URGENCE SANAD : $prenom a besoin d\'aide. $ou';
  }

  /// 3. Envoi du SMS à TOUS les contacts.
  ///
  /// Version actuelle : ouvre l'application SMS du téléphone avec les numéros
  /// et le message déjà remplis ; il reste un appui sur « Envoyer ».
  /// (Aucune permission spéciale, accepté par le Play Store.)
  /// Version suivante prévue : envoi automatique avec la permission SEND_SMS.
  Future<bool> envoyerSms(List<ContactUrgence> contacts, String message) async {
    if (contacts.isEmpty) return false;
    final numeros = contacts.map((c) => c.telephone).join(',');
    // Uri.encodeComponent : les espaces deviennent %20 (et non « + »).
    final uri = Uri.parse('sms:$numeros?body=${Uri.encodeComponent(message)}');
    try {
      return await launchUrl(uri);
    } catch (_) {
      return false;
    }
  }

  /// 4. Historique de l'alerte, enregistré APRÈS l'envoi.
  Future<void> enregistrer(AlerteUrgence alerte) =>
      _db.collection('alertes').add(alerte.versFirestore());

  /// Ouvre le composeur téléphonique (appeler un proche ou le SAMU).
  Future<void> appeler(String numero) => launchUrl(Uri(scheme: 'tel', path: numero));
}
