import 'dart:async';
import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';

import '../models/besoin.dart';

/// Ce que l'assistant a compris d'une demande dictée.
class DemandeComprise {
  const DemandeComprise({
    required this.categorie,
    required this.description,
    required this.estUrgent,
    this.budget,
    required this.parIA,
  });

  final Categorie categorie;

  /// La demande reformulée, courte et claire pour un bénévole.
  final String description;
  final bool estUrgent;

  /// Montant en dinars, seulement si la personne l'a cité.
  final double? budget;

  /// true : compris par Gemini. false : analyse de secours, sur le téléphone.
  final bool parIA;
}

/// Assistant IA de SANAD : transforme une phrase libre (français, derja,
/// arabe, mélangés) en formulaire « Déclarer un besoin » déjà rempli.
///
/// Utilise Gemini via Firebase AI Logic. Si l'IA ne répond pas (pas d'Internet,
/// service non activé…), une analyse par mots-clés prend le relais :
/// la personne n'est jamais bloquée.
class AssistantService {
  AssistantService({GenerativeModel? modele}) : _modeleInjecte = modele;

  final GenerativeModel? _modeleInjecte;

  /// Le format de réponse imposé à Gemini : du JSON qui suit exactement
  /// notre modèle Besoin (diagramme de classes UML).
  static final _schema = Schema.object(
    properties: {
      'categorie': Schema.enumString(
        enumValues: Categorie.values.map((c) => c.name).toList(),
      ),
      'description': Schema.string(),
      'estUrgent': Schema.boolean(),
      'budget': Schema.number(),
    },
    optionalProperties: ['budget'],
  );

  GenerativeModel get _modele =>
      _modeleInjecte ??
      FirebaseAI.googleAI().generativeModel(
        model: 'gemini-3.5-flash-lite', // rapide et léger
        generationConfig: GenerationConfig(
          responseMimeType: 'application/json',
          responseSchema: _schema,
          temperature: 0, // même phrase → même réponse
        ),
      );

  static String _consigne(String texte) => '''
Tu es l'assistant de SANAD, une application d'entraide en Tunisie pour des
personnes en situation de handicap. La personne a dicté sa demande à voix
haute : elle peut parler français, derja tunisienne ou arabe, mélangés, et la
reconnaissance vocale fait parfois des fautes.

Déduis :
- categorie : "pharmacie" (médicaments, ordonnance), "courses" (nourriture,
  produits du quotidien), "transport" (trajet, hôpital, rendez-vous) ou
  "autre" (tout le reste).
- description : la demande reformulée en français simple, 12 mots maximum,
  claire pour un bénévole. Garde les noms de médicaments et les quantités.
- estUrgent : true seulement si la personne exprime une urgence.
- budget : en dinars tunisiens, seulement si un montant est cité.

Demande : « $texte »
''';

  /// Analyse [texte]. Ne lance jamais d'erreur : en cas de problème,
  /// renvoie l'analyse de secours.
  Future<DemandeComprise> comprendre(String texte) async {
    try {
      final reponse = await _modele
          .generateContent([Content.text(_consigne(texte))])
          .timeout(const Duration(seconds: 8)); // pas d'attente infinie
      final json = jsonDecode(reponse.text ?? '') as Map<String, dynamic>;
      return DemandeComprise(
        categorie: Categorie.values.asNameMap()[json['categorie']] ?? Categorie.autre,
        description: (json['description'] as String?)?.trim().isNotEmpty == true
            ? (json['description'] as String).trim()
            : texte.trim(),
        estUrgent: json['estUrgent'] == true,
        budget: (json['budget'] as num?)?.toDouble(),
        parIA: true,
      );
    } catch (_) {
      return analyseLocale(texte);
    }
  }

  // ---------------------------------------------------------------------------
  // Analyse de secours : mots-clés en français, derja (lettres latines) et arabe.
  // ---------------------------------------------------------------------------

  static const _motsCles = {
    Categorie.pharmacie: [
      'pharmacie', 'médicament', 'medicament', 'doliprane', 'ordonnance',
      'sirop', 'pansement', 'dwa', 'dawa', 'farmasi', 'pharmacien',
      'دواء', 'دوا', 'فارمسي', 'صيدلية',
    ],
    Categorie.courses: [
      'courses', 'pain', 'lait', 'eau', 'marché', 'marche', 'épicerie',
      'fruits', 'légumes', 'khobz', 'hlib', '7lib', 'souk',
      'خبز', 'حليب', 'ماء', 'سوق', 'قضية',
    ],
    Categorie.transport: [
      'transport', 'hôpital', 'hopital', 'rendez-vous', 'taxi', 'emmener',
      'accompagner', 'trajet', 'sbitar', 'spitar', 'louage',
      'سبيطار', 'مستشفى', 'تاكسي', 'نوصل',
    ],
  };

  static const _motsUrgents = [
    'urgent', 'urgence', 'vite', 'tout de suite', 'maintenant', 'immédiatement',
    'fissa', 'zarba', 'bel zarba', 'darouri', 'ضروري', 'بالزربة', 'فيسع', 'توا',
  ];

  /// Public pour pouvoir le tester sans Internet (test/assistant_test.dart).
  static DemandeComprise analyseLocale(String texte) {
    final t = texte.toLowerCase();
    // Latin : le mot doit commencer un mot (« médicament » trouve « médicaments »).
    // Arabe : simple recherche, car les préfixes s'y collent (« للسبيطار »).
    bool contient(String mot) => RegExp(r'^[\x00-\x7F\u00C0-\u017F\s\-]+$').hasMatch(mot)
        ? RegExp('(^|[^\\p{L}])${RegExp.escape(mot)}', unicode: true).hasMatch(t)
        : t.contains(mot);

    var categorie = Categorie.autre;
    var meilleurScore = 0;
    for (final entree in _motsCles.entries) {
      final score = entree.value.where(contient).length;
      if (score > meilleurScore) {
        meilleurScore = score;
        categorie = entree.key;
      }
    }
    final montant = RegExp(r'(\d+(?:[.,]\d+)?)\s*(dt|dinars?|د)', caseSensitive: false).firstMatch(t);
    return DemandeComprise(
      categorie: categorie,
      description: texte.trim(),
      estUrgent: _motsUrgents.any(contient),
      budget: montant == null ? null : double.tryParse(montant.group(1)!.replaceAll(',', '.')),
      parIA: false,
    );
  }
}
