import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../demo.dart';
import '../../models/besoin.dart';
import '../../services/besoin_service.dart';
import '../../services/localisation_service.dart';
import '../../theme.dart';
import '../../widgets/bouton_dictee.dart';
import '../../widgets/carte_ombree.dart';
import '../../widgets/categorie_visuel.dart';
import '../../widgets/sanad_button.dart';

/// Déclarer un besoin (maquette s04).
///
/// Parcours « 3 appuis » : (1) tuile sur l'accueil → (2) « Vérifier et envoyer »
/// → (3) « Confirmer » dans le récapitulatif. Le lieu est trouvé automatiquement,
/// la demande peut être dictée à la voix.
class DeclarerScreen extends StatefulWidget {
  const DeclarerScreen({super.key, required this.categorie, this.demarrerDictee = false});

  final Categorie categorie;

  /// true quand on arrive depuis « Dicter ma demande » sur l'accueil.
  final bool demarrerDictee;

  @override
  State<DeclarerScreen> createState() => _DeclarerScreenState();
}

class _DeclarerScreenState extends State<DeclarerScreen> {
  final _service = BesoinService();
  final _description = TextEditingController();

  /// Suggestions en un appui, selon la catégorie : moins de texte à taper.
  static const _suggestions = {
    Categorie.pharmacie: ['Doliprane', 'Mon ordonnance', 'Pansements', 'Sirop'],
    Categorie.courses: ['Pain', 'Lait', 'Eau', 'Fruits et légumes'],
    Categorie.transport: ['Hôpital', 'Rendez-vous médical', 'Mairie', 'Retour à la maison'],
    Categorie.autre: ['Aide à domicile', 'Démarche administrative', 'Réparation'],
  };

  /// Choix de budget proposés : null = aucun budget.
  static const _budgets = <double?>[null, 20, 50];
  double? _budget;
  bool _benevole = true;
  bool _urgent = false;

  ResultatPosition? _position; // null = recherche en cours
  bool _envoiEnCours = false;

  @override
  void initState() {
    super.initState();
    _chercherPosition(); // le lieu se remplit tout seul : rien à taper
  }

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _chercherPosition() async {
    setState(() => _position = null);
    final resultat = await LocalisationService.positionActuelle(delai: const Duration(seconds: 8));
    if (mounted) setState(() => _position = resultat);
  }

  /// Texte dicté : on remplace le contenu du champ et on place le curseur à la fin.
  void _recevoirDictee(String texte) {
    _description.value = TextEditingValue(
      text: texte,
      selection: TextSelection.collapsed(offset: texte.length),
    );
  }

  /// Ajoute une suggestion au texte (séparée par une virgule).
  void _ajouterSuggestion(String mot) {
    final actuel = _description.text.trim();
    final texte = actuel.isEmpty ? mot : '$actuel, ${mot.toLowerCase()}';
    _description.value = TextEditingValue(
      text: texte,
      selection: TextSelection.collapsed(offset: texte.length),
    );
  }

  /// Appui 2 : vérifier, puis ouvrir le récapitulatif.
  Future<void> _verifier() async {
    if (_description.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Décrivez votre besoin en quelques mots, ou dictez-le.'),
      ));
      return;
    }
    final confirme = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: SanadCouleurs.fond,
      builder: (_) => _Recapitulatif(
        categorie: widget.categorie,
        description: _description.text.trim(),
        position: _position,
        budget: _budget,
        benevole: _benevole,
        urgent: _urgent,
      ),
    );
    if (confirme == true) await _envoyer(); // appui 3
  }

  Future<void> _envoyer() async {
    setState(() => _envoiEnCours = true); // désactive le bouton : pas de double envoi
    final p = _position?.position;
    try {
      final id = await _service.declarer(Besoin(
        categorie: widget.categorie,
        description: _description.text.trim(),
        demandeurId: idPersonneDemo,
        budget: _budget,
        estBenevole: _benevole,
        estUrgent: _urgent,
        lieu: p == null ? null : GeoPoint(p.latitude, p.longitude),
      ));
      HapticFeedback.mediumImpact();
      // Après un « await », l'écran a pu être fermé : on vérifie avant d'utiliser context.
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Demande envoyée aux intervenants proches.'),
      ));
      context.go('/demandes/$id'); // ouvre le suivi en temps réel
    } catch (erreur) {
      if (!mounted) return;
      setState(() => _envoiEnCours = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Envoi impossible, vérifiez votre connexion. ($erreur)'),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(widget.categorie.libelle)),
      body: ListView(
        // 120 px en bas : place pour le bouton URGENCE.
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
        children: [
          const _Progression(etape: 2, total: 3),
          const SizedBox(height: 16),

          // ---- Ma demande : texte ou voix ----
          Text('Ma demande', style: textes.titleMedium),
          const SizedBox(height: 8),
          TextField(
            controller: _description,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(hintText: 'Ex. : Doliprane 1000 mg, deux boîtes'),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final mot in _suggestions[widget.categorie]!)
                ActionChip(
                  avatar: const Icon(Icons.add, size: 18),
                  label: Text(mot),
                  side: SanadMesures.cote,
                  backgroundColor: widget.categorie.couleurClaire,
                  onPressed: () => _ajouterSuggestion(mot),
                ),
            ],
          ),
          const SizedBox(height: 14),
          BoutonDictee(onTexte: _recevoirDictee, demarrerAuto: widget.demarrerDictee),
          const SizedBox(height: 20),

          // ---- Où ? (rempli automatiquement) ----
          _CarteLieu(position: _position, onReessayer: _chercherPosition),
          const SizedBox(height: 20),

          // ---- Budget ----
          Text('Budget', style: textes.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              for (final montant in _budgets)
                ChoiceChip(
                  label: Text(montant == null ? 'Aucun' : '${montant.toInt()} DT'),
                  selected: _budget == montant,
                  selectedColor: SanadCouleurs.jaune,
                  side: SanadMesures.cote,
                  onSelected: (_) => setState(() => _budget = montant),
                ),
            ],
          ),
          const SizedBox(height: 16),

          // ---- Options ----
          CarteOmbree(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.volunteer_activism, size: 28),
                  title: const Text('Aide bénévole'),
                  subtitle: const Text('Sans rémunération de l\'intervenant'),
                  value: _benevole,
                  onChanged: (v) => setState(() => _benevole = v),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: Icon(Icons.priority_high,
                      size: 28, color: _urgent ? SanadCouleurs.corail : null),
                  title: const Text('C\'est urgent'),
                  subtitle: const Text('Affiché en priorité aux intervenants'),
                  value: _urgent,
                  onChanged: (v) => setState(() => _urgent = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SanadButton(
            texte: _envoiEnCours ? 'Envoi en cours…' : 'Vérifier et envoyer',
            icone: _envoiEnCours ? Icons.hourglass_top : Icons.send,
            onPressed: _envoiEnCours ? null : _verifier,
          ),
        ],
      ),
    );
  }
}

/// Barre d'étapes « Étape 2 sur 3 ».
class _Progression extends StatelessWidget {
  const _Progression({required this.etape, required this.total});

  final int etape;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Étape $etape sur $total',
      excludeSemantics: true,
      child: Row(
        children: [
          for (var i = 1; i <= total; i++) ...[
            Expanded(
              child: Container(
                height: 10,
                decoration: BoxDecoration(
                  color: i <= etape ? SanadCouleurs.noir : SanadCouleurs.blanc,
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: SanadCouleurs.noir, width: 1.5),
                ),
              ),
            ),
            if (i < total) const SizedBox(width: 6),
          ],
          const SizedBox(width: 12),
          Text('Étape $etape/$total', style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

/// Carte « Où ? » : recherche → position trouvée → ou échec avec « Réessayer ».
class _CarteLieu extends StatelessWidget {
  const _CarteLieu({required this.position, required this.onReessayer});

  final ResultatPosition? position;
  final VoidCallback onReessayer;

  @override
  Widget build(BuildContext context) {
    final enCours = position == null;
    final ok = position?.ok ?? false;
    final p = position?.position;

    return CarteOmbree(
      couleur: ok ? const Color(0xFFDCF3E5) : SanadCouleurs.blanc,
      child: Semantics(
        liveRegion: true, // TalkBack annonce le changement d'état
        child: Row(
          children: [
            Icon(ok ? Icons.location_on : Icons.location_searching, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    enCours ? 'Recherche de votre position…' : (ok ? 'Position trouvée' : 'Position non trouvée'),
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  if (enCours)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: LinearProgressIndicator(),
                    )
                  else
                    Text(
                      ok
                          ? 'Les intervenants proches pourront vous trouver '
                              '(${p!.latitude.toStringAsFixed(4)}, ${p.longitude.toStringAsFixed(4)})'
                          : '${position!.raison} Vous pouvez envoyer quand même.',
                      style: const TextStyle(fontSize: 15),
                    ),
                ],
              ),
            ),
            if (!enCours)
              IconButton(
                tooltip: 'Actualiser la position',
                onPressed: onReessayer,
                icon: const Icon(Icons.refresh),
              ),
          ],
        ),
      ),
    );
  }
}

/// Récapitulatif avant l'envoi (appui 3 : « Confirmer »).
class _Recapitulatif extends StatelessWidget {
  const _Recapitulatif({
    required this.categorie,
    required this.description,
    required this.position,
    required this.budget,
    required this.benevole,
    required this.urgent,
  });

  final Categorie categorie;
  final String description;
  final ResultatPosition? position;
  final double? budget;
  final bool benevole;
  final bool urgent;

  Widget _ligne(IconData icone, String texte) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icone, size: 24),
            const SizedBox(width: 12),
            Expanded(child: Text(texte, style: const TextStyle(fontSize: 17))),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Vérifiez votre demande', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            CarteOmbree(
              couleur: categorie.couleurClaire,
              child: Column(
                children: [
                  _ligne(categorie.icone, categorie.libelle),
                  _ligne(Icons.notes, description),
                  _ligne(Icons.place,
                      (position?.ok ?? false) ? 'Ma position actuelle' : 'Sans position'),
                  _ligne(Icons.payments, budget == null ? 'Sans budget' : 'Budget : ${budget!.toInt()} DT'),
                  _ligne(Icons.volunteer_activism, benevole ? 'Aide bénévole' : 'Service payé'),
                  if (urgent) _ligne(Icons.priority_high, 'Urgent'),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SanadButton(
              texte: 'Confirmer l\'envoi',
              icone: Icons.check_circle,
              couleur: SanadCouleurs.vert,
              onPressed: () => Navigator.of(context).pop(true),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.of(context).pop(false),
                icon: const Icon(Icons.edit),
                label: const Text('Modifier'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
