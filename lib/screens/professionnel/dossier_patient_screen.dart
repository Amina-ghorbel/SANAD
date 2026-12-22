import 'package:material_ui/material_ui.dart';

import '../../services/session_courante.dart';
import '../../models/rendez_vous.dart';
import '../../models/traitement.dart';
import '../../services/auth_service.dart';
import '../../services/sante_service.dart';
import '../../theme.dart';
import '../../widgets/cartes_sante.dart';
import '../../widgets/formulaires_sante.dart';
import '../../widgets/sanad_button.dart';

/// Dossier d'un patient vu par le professionnel (maquette s11).
///
/// CODE CLÉ : le consentement est vérifié AVANT d'afficher quoi que ce soit.
///  - sans consentement actif : seul « Accès non autorisé » est affiché, et
///    AUCUNE lecture de dossiers/{patientId} n'est même démarrée ;
///  - si le patient retire son accord pendant la consultation, le flux
///    suivreConsentement passe à false et le dossier disparaît aussitôt.
class DossierPatientScreen extends StatefulWidget {
  const DossierPatientScreen({
    super.key,
    required this.patientId,
    this.proId,
    this.auth,
    this.sante,
  });

  final String patientId;

  /// Identifiant du professionnel ; sinon lu dans la session.
  final String? proId;
  final AuthService? auth;
  final SanteService? sante;

  @override
  State<DossierPatientScreen> createState() => _DossierPatientScreenState();
}

class _DossierPatientScreenState extends State<DossierPatientScreen> {
  late final _auth = widget.auth ?? AuthService();
  late final _service = widget.sante ?? SanteService();

  late final String _proId = widget.proId ?? _auth.session?.uid ?? SessionCourante.instance.uid ?? '';

  late final Stream<bool> _consentement =
      _service.suivreConsentement(widget.patientId, _proId);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: _consentement,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _refuse('Impossible de vérifier l\'autorisation du patient.');
        }
        if (!snapshot.hasData) {
          return Scaffold(
            appBar: AppBar(title: const Text('Dossier patient')),
            body: const Center(child: CircularProgressIndicator(color: SanadCouleurs.noir)),
          );
        }
        if (snapshot.data != true) {
          return _refuse(
              'Ce patient ne vous a pas autorisé à consulter son dossier, ou a retiré son autorisation.');
        }
        // Le contenu n'est créé (et ses lectures démarrées) qu'ICI.
        return _DossierContenu(patientId: widget.patientId, proId: _proId, service: _service);
      },
    );
  }

  Widget _refuse(String explication) => Scaffold(
        appBar: AppBar(title: const Text('Dossier patient')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Semantics(
              liveRegion: true,
              child: MessageCarte(icone: Icons.lock, texte: 'Accès non autorisé. $explication'),
            ),
          ],
        ),
      );
}

class _DossierContenu extends StatefulWidget {
  const _DossierContenu({
    required this.patientId,
    required this.proId,
    required this.service,
  });

  final String patientId;
  final String proId;
  final SanteService service;

  @override
  State<_DossierContenu> createState() => _DossierContenuState();
}

class _DossierContenuState extends State<_DossierContenu> {
  SanteService get _service => widget.service;

  late final Future<String> _nom = _service.nomDe(widget.patientId).catchError((Object _) => 'Patient');
  late final Stream<List<Traitement>> _traitements = _service.traitements(widget.patientId);
  late final Stream<List<RendezVous>> _rendezVous = _service.rendezVous(widget.patientId);
  late final Stream<DateTime?> _miseAJour = _service.derniereMiseAJour(widget.patientId);

  void _afficher(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  /// Le service lève « Accès refusé… » si le consentement a été retiré entre-temps.
  void _ecrire(Future<void> ecriture) {
    ecriture.catchError((Object e) =>
        _afficher(e.toString().replaceFirst('Exception: ', '')));
  }

  Future<void> _ajouterTraitement() async {
    final traitement = await demanderTraitement(context);
    if (traitement != null) {
      _ecrire(_service.ajouterTraitement(widget.patientId, traitement, proId: widget.proId));
    }
  }

  Future<void> _ajouterRendezVous() async {
    final rdv = await demanderRendezVous(context);
    if (rdv != null) {
      _ecrire(_service.ajouterRendezVous(widget.patientId, rdv, proId: widget.proId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Dossier patient')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _entete(textes),
          const SizedBox(height: 24),
          Semantics(header: true, child: Text('Traitements en cours', style: textes.titleLarge)),
          const SizedBox(height: 12),
          _traitementsEnCours(),
          const SizedBox(height: 4),
          SanadButton(
            texte: 'Ajouter un traitement',
            icone: Icons.add,
            couleur: SanadCouleurs.vert,
            onPressed: _ajouterTraitement,
          ),
          const SizedBox(height: 24),
          Semantics(header: true, child: Text('Rendez-vous', style: textes.titleLarge)),
          const SizedBox(height: 12),
          _rendezVousListe(),
          const SizedBox(height: 4),
          SanadButton(
            texte: 'Planifier un rendez-vous',
            icone: Icons.event,
            couleur: SanadCouleurs.vert,
            onPressed: _ajouterRendezVous,
          ),
        ],
      ),
    );
  }

  Widget _entete(TextTheme textes) => FutureBuilder<String>(
        future: _nom,
        builder: (context, snapshot) {
          final nom = snapshot.data ?? 'Patient';
          return MessageCarteTitre(
            titre: nom,
            icone: Icons.person,
            lignes: [
              const Row(children: [
                Icon(Icons.lock_open, size: 20),
                SizedBox(width: 6),
                Text('Accès autorisé'),
              ]),
              StreamBuilder<DateTime?>(
                stream: _miseAJour,
                builder: (context, s) => s.data == null
                    ? const SizedBox.shrink()
                    : Text('Dernière mise à jour : ${formaterDate(s.data!)}'),
              ),
            ],
          );
        },
      );

  Widget _traitementsEnCours() => StreamBuilder<List<Traitement>>(
        stream: _traitements,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const MessageCarte(
                icone: Icons.error_outline, texte: 'Lecture des traitements refusée.');
          }
          if (!snapshot.hasData) {
            return const Center(
                child: CircularProgressIndicator(color: SanadCouleurs.noir));
          }
          final liste = snapshot.data!;
          if (liste.isEmpty) {
            return const MessageCarte(
                icone: Icons.medication_outlined, texte: 'Aucun traitement enregistré.');
          }
          return Column(
            children: [
              for (final t in liste)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: CarteTraitement(traitement: t),
                ),
            ],
          );
        },
      );

  Widget _rendezVousListe() => StreamBuilder<List<RendezVous>>(
        stream: _rendezVous,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const MessageCarte(
                icone: Icons.error_outline, texte: 'Lecture des rendez-vous refusée.');
          }
          if (!snapshot.hasData) {
            return const Center(
                child: CircularProgressIndicator(color: SanadCouleurs.noir));
          }
          final maintenant = DateTime.now();
          final liste = snapshot.data!;
          if (liste.isEmpty) {
            return const MessageCarte(
                icone: Icons.event_available, texte: 'Aucun rendez-vous.');
          }
          return Column(
            children: [
              for (final r in liste)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: CarteRendezVous(rdv: r, passe: r.dateHeure.isBefore(maintenant)),
                ),
            ],
          );
        },
      );
}
