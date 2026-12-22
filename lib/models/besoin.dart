import 'package:cloud_firestore/cloud_firestore.dart';

/// Statut d'une demande : c'est l'énumération StatutBesoin du diagramme de classes.
/// Chaque valeur porte son libellé affiché à l'écran.
enum StatutBesoin {
  enAttente('En attente'),
  accepte('Acceptée'),
  enCours('En cours'),
  termine('Terminée'),

  /// Annulée par la personne avant qu'un intervenant ne l'accepte.
  annule('Annulée');

  const StatutBesoin(this.libelle);
  final String libelle;

  /// Les 4 étapes du parcours normal (sans « Annulée »).
  static const parcours = [enAttente, accepte, enCours, termine];

  /// Demande encore active (ni terminée ni annulée).
  bool get estActive => this != termine && this != annule;
}

/// Catégories proposées sur l'écran d'accueil (les 4 grosses tuiles).
enum Categorie {
  pharmacie('Pharmacie'),
  courses('Courses'),
  transport('Transport'),
  autre('Autre service');

  const Categorie(this.libelle);
  final String libelle;
}

/// Classe Besoin du diagramme de classes UML.
///
/// Elle sait se convertir dans les deux sens :
///  - versFirestore()          : objet Dart  -> document Firestore (Map)
///  - Besoin.depuisFirestore() : document Firestore -> objet Dart
class Besoin {
  const Besoin({
    this.id,
    required this.categorie,
    required this.description,
    required this.demandeurId,
    this.budget,
    this.estBenevole = true,
    this.estUrgent = false,
    this.lieu,
    this.statut = StatutBesoin.enAttente,
    this.intervenantId,
    this.dateCreation,
  });

  /// Identifiant du document Firestore (null tant que le besoin n'est pas enregistré).
  final String? id;
  final Categorie categorie;
  final String description;

  /// Qui demande de l'aide (la personne en situation de handicap).
  final String demandeurId;

  /// Budget en dinars ; null = pas de budget.
  final double? budget;
  final bool estBenevole;

  /// La personne a signalé que c'est urgent (affiché en priorité aux intervenants).
  final bool estUrgent;

  /// Où rendre le service (position GPS au moment de la déclaration ; null si indisponible).
  final GeoPoint? lieu;
  final StatutBesoin statut;

  /// Intervenant qui a accepté la demande (null tant que personne n'a accepté).
  final String? intervenantId;
  final DateTime? dateCreation;

  /// Objet Dart -> document Firestore.
  /// Les énumérations sont stockées en texte (ex. 'enAttente') grâce à .name.
  Map<String, dynamic> versFirestore() => {
        'categorie': categorie.name,
        'description': description,
        'demandeurId': demandeurId,
        'budget': budget,
        'estBenevole': estBenevole,
        'estUrgent': estUrgent,
        'lieu': lieu,
        'statut': statut.name,
        'intervenantId': intervenantId,
        // Heure fixée par le serveur Firebase, pas par le téléphone.
        'dateCreation': FieldValue.serverTimestamp(),
      };

  /// Document Firestore -> objet Dart.
  /// Les « ?? » donnent une valeur par défaut si un champ manque.
  factory Besoin.depuisFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    return Besoin(
      id: doc.id,
      categorie: Categorie.values.asNameMap()[d['categorie']] ?? Categorie.autre,
      description: d['description'] as String? ?? '',
      demandeurId: d['demandeurId'] as String? ?? '',
      budget: (d['budget'] as num?)?.toDouble(),
      estBenevole: d['estBenevole'] as bool? ?? true,
      estUrgent: d['estUrgent'] as bool? ?? false,
      lieu: d['lieu'] as GeoPoint?,
      statut: StatutBesoin.values.asNameMap()[d['statut']] ?? StatutBesoin.enAttente,
      intervenantId: d['intervenantId'] as String?,
      dateCreation: (d['dateCreation'] as Timestamp?)?.toDate(),
    );
  }
}
