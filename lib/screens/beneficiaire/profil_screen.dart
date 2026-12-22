import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/session_courante.dart';
import '../../models/contact_urgence.dart';
import '../../models/numero_telephone.dart';
import '../../models/utilisateur.dart';
import '../../services/auth_service.dart';
import '../../services/utilisateur_service.dart';
import '../../theme.dart';
import '../../widgets/sanad_button.dart';
import '../../widgets/sanad_card.dart';

/// Mon profil avec les contacts d'urgence (maquette s12).
class ProfilScreen extends StatefulWidget {
  const ProfilScreen({super.key, this.auth, this.utilisateurs});

  final AuthService? auth;
  final UtilisateurService? utilisateurs;

  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> {
  late final _auth = widget.auth ?? AuthService();
  late final _service = widget.utilisateurs ?? UtilisateurService();

  late final Session? _session = _auth.session;

  // Personne connectée (le routeur garantit qu'il y en a une).
  late final String _uid = _session?.uid ?? SessionCourante.instance.uid ?? '';

  // Les flux sont créés une seule fois, pas à chaque reconstruction.
  late final Stream<Utilisateur?> _profil = _service.suivre(_uid);
  late final Stream<List<ContactUrgence>> _contacts = _service.contacts(_uid);

  void _afficher(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  /// Sans Internet, Firestore affiche tout de suite la modification (copie
  /// locale) et l'envoie plus tard : on n'attend donc pas la réponse du serveur.
  void _ecrire(Future<void> ecriture) {
    ecriture.catchError((Object _) => _afficher('Modification refusée ou impossible.'));
  }

  Future<void> _modifierNom(String actuel) async {
    final nom = await showDialog<String>(
      context: context,
      builder: (_) => _DialogueNom(actuel),
    );
    if (nom != null) _ecrire(_service.modifierNom(_uid, nom));
  }

  Future<void> _editerContact([ContactUrgence? contact]) async {
    final resultat = await showModalBottomSheet<ContactUrgence>(
      context: context,
      useRootNavigator: true, // passe par-dessus la barre du bas
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: SanadCouleurs.fond,
      builder: (_) => _FormulaireContact(contact),
    );
    if (resultat != null) _ecrire(_service.enregistrerContact(_uid, resultat));
  }

  Future<void> _supprimer(ContactUrgence contact) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (dialogue) => AlertDialog(
        title: Text('Supprimer ${contact.nom} ?'),
        content: const Text('Ce proche ne recevra plus vos alertes.'),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.pop(dialogue, false),
            icon: const Icon(Icons.close),
            label: const Text('Annuler'),
          ),
          TextButton.icon(
            onPressed: () => Navigator.pop(dialogue, true),
            icon: const Icon(Icons.delete),
            label: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirme == true) _ecrire(_service.supprimerContact(_uid, contact.id!));
  }

  Future<void> _deconnecter() async {
    if (_session != null) await _auth.deconnecter();
    if (mounted) context.go('/connexion');
  }

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Mon profil')),
      body: ListView(
        // 120 px en bas : place pour le bouton URGENCE (SanadShell).
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
        children: [
          _carteIdentite(textes),
          const SizedBox(height: 24),
          Semantics(header: true, child: Text('Contacts d\'urgence', style: textes.titleLarge)),
          const SizedBox(height: 4),
          const Text('Ils reçoivent un SMS avec votre position quand vous lancez une alerte.'),
          const SizedBox(height: 12),
          _listeContacts(),
          SanadButton(
            texte: 'Ajouter un contact',
            icone: Icons.person_add,
            onPressed: _editerContact,
          ),
          const SizedBox(height: 24),
          Semantics(header: true, child: Text('Médecins autorisés', style: textes.titleLarge)),
          const SizedBox(height: 12),
          // À brancher sur accorderConsentement / revoquerConsentement (module Santé).
          const SanadCard(
            child: Row(
              children: [
                Icon(Icons.health_and_safety, size: 28),
                SizedBox(width: 14),
                Expanded(child: Text('Bientôt disponible avec le module Santé.')),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SanadButton(
            texte: _session == null ? 'Se connecter' : 'Se déconnecter',
            icone: _session == null ? Icons.login : Icons.logout,
            couleur: SanadCouleurs.blanc,
            onPressed: _deconnecter,
          ),
        ],
      ),
    );
  }

  Widget _carteIdentite(TextTheme textes) => StreamBuilder<Utilisateur?>(
        stream: _profil,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const SanadCard(child: Text('Impossible de charger le profil.'));
          }
          final u = snapshot.data;
          final telephone = u?.telephone ?? _session?.telephone ?? '';
          final carte = SanadCard(
            couleur: SanadCouleurs.orange,
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: SanadCouleurs.blanc,
                  foregroundColor: SanadCouleurs.noir,
                  child: Text(u?.initiale ?? '?', style: textes.titleLarge),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(u?.nom ?? 'Profil non renseigné', style: textes.titleMedium),
                      if (telephone.isNotEmpty) Text(telephone),
                      Text(u?.role.libelle ?? ''),
                    ],
                  ),
                ),
                if (u != null)
                  IconButton(
                    tooltip: 'Modifier mon nom',
                    onPressed: () => _modifierNom(u.nom),
                    icon: const Icon(Icons.edit),
                  ),
              ],
            ),
          );
          if (u == null) return carte;
          return Column(
            children: [
              carte,
              const SizedBox(height: 12),
              SanadCard(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: SwitchListTile(
                  secondary: const Icon(Icons.personal_injury_outlined, size: 30),
                  title: const Text('Détection de chute'),
                  subtitle: const Text(
                      'Si le téléphone détecte une chute, l\'alerte s\'ouvre toute seule.'),
                  value: u.detectionChute,
                  onChanged: (actif) =>
                      _ecrire(_service.modifierDetectionChute(_uid, actif)),
                ),
              ),
            ],
          );
        },
      );

  Widget _listeContacts() => StreamBuilder<List<ContactUrgence>>(
        stream: _contacts,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text('Impossible de charger les contacts.'),
            );
          }
          if (!snapshot.hasData) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator(color: SanadCouleurs.noir)),
            );
          }
          if (snapshot.data!.isEmpty) {
            return const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: SanadCard(child: Text('Aucun contact pour l\'instant. Ajoutez un proche.')),
            );
          }
          return Column(
            children: [
              for (final c in snapshot.data!)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: SanadCard(
                    padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: SanadCouleurs.fond,
                          foregroundColor: SanadCouleurs.noir,
                          child: Text(c.initiale),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(c.nom, style: Theme.of(context).textTheme.titleMedium),
                              Text(c.telephone),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Modifier ${c.nom}',
                          onPressed: () => _editerContact(c),
                          icon: const Icon(Icons.edit),
                        ),
                        IconButton(
                          tooltip: 'Supprimer ${c.nom}',
                          onPressed: () => _supprimer(c),
                          icon: const Icon(Icons.delete),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      );
}

class _DialogueNom extends StatefulWidget {
  const _DialogueNom(this.actuel);
  final String actuel;

  @override
  State<_DialogueNom> createState() => _DialogueNomState();
}

class _DialogueNomState extends State<_DialogueNom> {
  late final _nom = TextEditingController(text: widget.actuel);

  @override
  void dispose() {
    _nom.dispose();
    super.dispose();
  }

  void _valider() {
    final nom = _nom.text.trim();
    if (nom.isNotEmpty) Navigator.pop(context, nom);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Mon nom'),
        content: TextField(
          controller: _nom,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          onSubmitted: (_) => _valider(),
          decoration: const InputDecoration(labelText: 'Votre nom'),
        ),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
            label: const Text('Annuler'),
          ),
          TextButton.icon(
            onPressed: _valider,
            icon: const Icon(Icons.check),
            label: const Text('Enregistrer'),
          ),
        ],
      );
}

/// Formulaire d'ajout ou de modification d'un contact (nom + téléphone).
class _FormulaireContact extends StatefulWidget {
  const _FormulaireContact(this.contact);
  final ContactUrgence? contact;

  @override
  State<_FormulaireContact> createState() => _FormulaireContactState();
}

class _FormulaireContactState extends State<_FormulaireContact> {
  final _formulaire = GlobalKey<FormState>();
  late final _nom = TextEditingController(text: widget.contact?.nom);
  late final _telephone = TextEditingController(text: widget.contact?.telephone);

  @override
  void dispose() {
    _nom.dispose();
    _telephone.dispose();
    super.dispose();
  }

  void _valider() {
    if (!_formulaire.currentState!.validate()) return;
    Navigator.pop(
      context,
      ContactUrgence(
        id: widget.contact?.id,
        nom: _nom.text.trim(),
        // Format international : indispensable pour l'envoi du SMS d'urgence.
        telephone: normaliserTelephone(_telephone.text)!,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      // viewInsets : le formulaire reste au-dessus du clavier.
      padding: EdgeInsets.fromLTRB(16, 0, 16, 24 + MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _formulaire,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.contact == null ? 'Nouveau contact' : 'Modifier le contact',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nom,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                  labelText: 'Nom du proche', prefixIcon: Icon(Icons.person)),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Entrez un nom.' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _telephone,
              keyboardType: TextInputType.phone,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d+ ]'))],
              decoration: const InputDecoration(
                  labelText: 'Téléphone',
                  hintText: '98 123 412',
                  prefixIcon: Icon(Icons.phone)),
              validator: (v) =>
                  normaliserTelephone(v ?? '') == null ? 'Numéro invalide.' : null,
              onFieldSubmitted: (_) => _valider(),
            ),
            const SizedBox(height: 16),
            SanadButton(
              texte: 'Enregistrer le contact',
              icone: Icons.check,
              couleur: SanadCouleurs.vert,
              onPressed: _valider,
            ),
          ],
        ),
      ),
    );
  }
}
