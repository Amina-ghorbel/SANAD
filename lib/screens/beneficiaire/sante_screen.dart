import 'package:material_ui/material_ui.dart';

import '../../demo.dart';
import '../../models/rendez_vous.dart';
import '../../models/traitement.dart';
import '../../services/auth_service.dart';
import '../../services/rappel_service.dart';
import '../../services/sante_service.dart';
import '../../theme.dart';
import '../../widgets/cartes_sante.dart';
import '../../widgets/formulaires_sante.dart';
import '../../widgets/medecins_autorises.dart';
import '../../widgets/sanad_button.dart';
import '../../widgets/sanad_card.dart';

/// Onglet « Santé » de la personne aidée (maquette s07) :
/// 3 onglets — Traitements, Rendez-vous, Médecins.
class SanteScreen extends StatefulWidget {
  const SanteScreen({super.key, this.auth, this.sante, this.rappels});

  final AuthService? auth;
  final SanteService? sante;
  final RappelService? rappels;

  @override
  State<SanteScreen> createState() => _SanteScreenState();
}

class _SanteScreenState extends State<SanteScreen> {
  late final _auth = widget.auth ?? AuthService();
  late final _service = widget.sante ?? SanteService();
  late final _rappels = widget.rappels ?? RappelService();

  // En mode démo (personne non connectée), on utilise l'identifiant de demo.dart.
  late final String _uid = _auth.session?.uid ?? idPersonneDemo;

  // Les flux sont créés une seule fois, pas à chaque reconstruction.
  late final Stream<List<Traitement>> _traitements = _service.traitements(_uid);
  late final Stream<List<RendezVous>> _rendezVous = _service.rendezVous(_uid);

  // Empreinte des traitements déjà programmés : évite de reprogrammer les
  // notifications à chaque reconstruction de l'écran.
  String _empreinte = '';

  void _afficher(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void _ecrire(Future<void> ecriture) {
    ecriture.catchError((Object _) => _afficher('Modification impossible.'));
  }

  /// Reprogramme les rappels quand la liste des traitements change
  /// (y compris un traitement ajouté par le médecin).
  void _synchroniserRappels(List<Traitement> liste) {
    final empreinte = liste
        .map((t) => '${t.id}|${t.heuresRappel.join(',')}|${t.dateDebut}|${t.dateFin}')
        .join(';');
    if (empreinte == _empreinte) return;
    _empreinte = empreinte;
    _rappels.synchroniser(liste);
  }

  Future<void> _ajouterTraitement() async {
    final traitement = await demanderTraitement(context);
    if (traitement != null) _ecrire(_service.ajouterTraitement(_uid, traitement));
  }

  Future<void> _ajouterRendezVous() async {
    final rdv = await demanderRendezVous(context);
    if (rdv != null) _ecrire(_service.ajouterRendezVous(_uid, rdv));
  }

  Future<bool> _confirmer(String titre) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (dialogue) => AlertDialog(
        title: Text(titre),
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
    return confirme == true;
  }

  Future<void> _supprimerTraitement(Traitement t) async {
    if (await _confirmer('Supprimer ${t.medicament} ?')) {
      _ecrire(_service.supprimerTraitement(_uid, t.id!));
    }
  }

  Future<void> _supprimerRendezVous(RendezVous r) async {
    if (await _confirmer('Supprimer le rendez-vous « ${r.motif} » ?')) {
      _ecrire(_service.supprimerRendezVous(_uid, r.id!));
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Ma santé'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.medication), text: 'Traitements'),
              Tab(icon: Icon(Icons.event), text: 'Rendez-vous'),
              Tab(icon: Icon(Icons.health_and_safety), text: 'Médecins'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _ongletTraitements(),
            _ongletRendezVous(),
            _ongletMedecins(),
          ],
        ),
      ),
    );
  }

  // 120 px en bas : place pour le bouton URGENCE (SanadShell).
  static const _marges = EdgeInsets.fromLTRB(16, 16, 16, 120);

  // ------------------------------------------------------------- traitements

  Widget _ongletTraitements() => StreamBuilder<List<Traitement>>(
        stream: _traitements,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ListView(padding: _marges, children: const [
              MessageCarte(
                  icone: Icons.error_outline, texte: 'Impossible de charger vos traitements.'),
            ]);
          }
          if (!snapshot.hasData) {
            return const Center(
                child: CircularProgressIndicator(color: SanadCouleurs.noir));
          }
          final traitements = snapshot.data!;
          _synchroniserRappels(traitements);
          final textes = Theme.of(context).textTheme;
          final maintenant = DateTime.now();
          final prochains = rappelsAVenir(traitements, maintenant).take(4).toList();

          return ListView(
            padding: _marges,
            children: [
              if (prochains.isNotEmpty) ...[
                _carteProchainRappel(prochains.first, maintenant),
                const SizedBox(height: 24),
              ],
              Semantics(header: true, child: Text('Mes traitements', style: textes.titleLarge)),
              const SizedBox(height: 12),
              if (traitements.isEmpty)
                const MessageCarte(
                    icone: Icons.medication_outlined,
                    texte: 'Aucun traitement pour l\'instant.')
              else
                for (final t in traitements)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: CarteTraitement(
                      traitement: t,
                      onSupprimer: () => _supprimerTraitement(t),
                    ),
                  ),
              const SizedBox(height: 4),
              SanadButton(
                texte: 'Ajouter un traitement',
                icone: Icons.add,
                couleur: SanadCouleurs.vert,
                onPressed: _ajouterTraitement,
              ),
              if (prochains.length > 1) ...[
                const SizedBox(height: 24),
                Semantics(
                    header: true, child: Text('Mes prochains rappels', style: textes.titleLarge)),
                const SizedBox(height: 12),
                for (final p in prochains)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: MessageCarte(
                      icone: Icons.alarm,
                      texte:
                          '${libelleJour(p.quand, maintenant)} · ${formaterHeure(p.quand)} — ${p.traitement.medicament}',
                    ),
                  ),
              ],
            ],
          );
        },
      );

  Widget _carteProchainRappel(RappelPrevu p, DateTime maintenant) {
    final textes = Theme.of(context).textTheme;
    return SanadCard(
      couleur: SanadCouleurs.violet,
      child: Row(
        children: [
          const Icon(Icons.alarm, size: 32),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Prochain rappel', style: textes.titleMedium),
                Text(
                    '${p.traitement.medicament} · ${libelleJour(p.quand, maintenant)} à ${formaterHeure(p.quand)}'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------- rendez-vous

  Widget _ongletRendezVous() => StreamBuilder<List<RendezVous>>(
        stream: _rendezVous,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ListView(padding: _marges, children: const [
              MessageCarte(
                  icone: Icons.error_outline,
                  texte: 'Impossible de charger vos rendez-vous.'),
            ]);
          }
          if (!snapshot.hasData) {
            return const Center(
                child: CircularProgressIndicator(color: SanadCouleurs.noir));
          }
          final textes = Theme.of(context).textTheme;
          final maintenant = DateTime.now();
          final aVenir =
              snapshot.data!.where((r) => !r.dateHeure.isBefore(maintenant)).toList();
          final passes = snapshot.data!
              .where((r) => r.dateHeure.isBefore(maintenant))
              .toList()
              .reversed
              .toList();

          return ListView(
            padding: _marges,
            children: [
              Semantics(header: true, child: Text('À venir', style: textes.titleLarge)),
              const SizedBox(height: 12),
              if (aVenir.isEmpty)
                const MessageCarte(
                    icone: Icons.event_available, texte: 'Aucun rendez-vous à venir.')
              else
                for (final r in aVenir)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: CarteRendezVous(rdv: r, onSupprimer: () => _supprimerRendezVous(r)),
                  ),
              const SizedBox(height: 4),
              SanadButton(
                texte: 'Ajouter un rendez-vous',
                icone: Icons.add,
                couleur: SanadCouleurs.vert,
                onPressed: _ajouterRendezVous,
              ),
              if (passes.isNotEmpty) ...[
                const SizedBox(height: 24),
                Semantics(header: true, child: Text('Passés', style: textes.titleLarge)),
                const SizedBox(height: 12),
                for (final r in passes)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: CarteRendezVous(rdv: r, passe: true),
                  ),
              ],
            ],
          );
        },
      );

  // ----------------------------------------------------------------- médecins

  Widget _ongletMedecins() => ListView(
        padding: _marges,
        children: [
          Semantics(
            header: true,
            child: Text('Médecins autorisés', style: Theme.of(context).textTheme.titleLarge),
          ),
          const SizedBox(height: 4),
          const Text('Seuls les médecins que vous autorisez peuvent voir votre dossier.'),
          const SizedBox(height: 12),
          MedecinsAutorises(patientId: _uid, service: _service),
        ],
      );
}
