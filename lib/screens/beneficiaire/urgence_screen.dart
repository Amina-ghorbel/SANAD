import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/session_courante.dart';
import '../../models/alerte_urgence.dart';
import '../../models/contact_urgence.dart';
import '../../services/localisation_service.dart';
import '../../services/urgence_service.dart';
import '../../theme.dart';
import '../../widgets/carte_ombree.dart';
import '../../widgets/sanad_button.dart';

/// Les états de l'écran d'urgence (machine à états).
enum _Etape { compteARebours, envoi, envoyee, sansContact, erreur }

/// Alerte d'urgence (maquette s06 et séquence 2 du diagramme UML).
///
/// 1. Compte à rebours de 5 s (évite les fausses alertes ; « Envoyer maintenant »
///    pour ne pas attendre, « Annuler » pour revenir).
/// 2. Position GPS et contacts d'urgence, EN PARALLÈLE pour gagner du temps.
/// 3. SMS à tous les contacts, avec un lien vers la position.
/// 4. Enregistrement dans Firestore APRÈS l'envoi (ne retarde jamais le SMS).
class UrgenceScreen extends StatefulWidget {
  const UrgenceScreen({super.key, this.apresChute = false});

  /// true : ouvert automatiquement après une chute détectée.
  final bool apresChute;

  @override
  State<UrgenceScreen> createState() => _UrgenceScreenState();
}

class _UrgenceScreenState extends State<UrgenceScreen> {
  // Secondes avant l'envoi automatique. Après une chute, on laisse plus de
  // temps à la personne pour annuler si tout va bien.
  late final int _duree = widget.apresChute ? 20 : 5;
  static const _numeroSamu = '190'; // SAMU en Tunisie

  final _service = UrgenceService();
  _Etape _etape = _Etape.compteARebours;
  late int _restant = _duree;
  Timer? _minuteur;

  // Avancement affiché pendant l'envoi
  bool? _positionOk; // null = en cours
  bool? _contactsOk;
  bool? _smsOk;

  List<ContactUrgence> _contacts = const [];
  DateTime? _heure;

  @override
  void initState() {
    super.initState();
    HapticFeedback.heavyImpact();
    _minuteur = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_restant <= 1) {
        t.cancel();
        _declencher();
      } else {
        HapticFeedback.selectionClick();
        setState(() => _restant--);
      }
    });
  }

  @override
  void dispose() {
    _minuteur?.cancel(); // indispensable : sinon le minuteur continue après fermeture
    super.dispose();
  }

  Future<void> _declencher() async {
    _minuteur?.cancel();
    if (_etape != _Etape.compteARebours) return; // évite un double déclenchement
    HapticFeedback.heavyImpact();
    setState(() => _etape = _Etape.envoi);

    try {
      // Position (5 s max) ET contacts en même temps : on n'attend que le plus lent.
      final (position, contacts) = await (
        LocalisationService.positionActuelle(),
        _service.lireContacts(SessionCourante.instance.uidObligatoire),
      ).wait;
      if (!mounted) return;
      setState(() {
        _positionOk = position.ok;
        _contactsOk = contacts.isNotEmpty;
        _contacts = contacts;
      });

      final pointGps = position.position == null
          ? null
          : GeoPoint(position.position!.latitude, position.position!.longitude);

      if (contacts.isEmpty) {
        // On garde quand même une trace de l'alerte.
        _service.enregistrer(AlerteUrgence(
                demandeurId: SessionCourante.instance.uidObligatoire, smsEnvoyes: 0, position: pointGps))
            .ignore();
        setState(() => _etape = _Etape.sansContact);
        return;
      }

      final message = _service.composerMessage(prenom: SessionCourante.instance.prenom.isEmpty ? 'Votre proche' : SessionCourante.instance.prenom, position: position.position);
      final envoye = await _service.envoyerSms(contacts, message);
      if (!mounted) return;
      setState(() => _smsOk = envoye);

      // Enregistrement APRÈS l'envoi, sans l'attendre (.ignore() : pas de blocage).
      _service.enregistrer(AlerteUrgence(
              demandeurId: SessionCourante.instance.uidObligatoire, smsEnvoyes: envoye ? contacts.length : 0, position: pointGps))
          .ignore();

      setState(() {
        _heure = DateTime.now();
        _etape = envoye ? _Etape.envoyee : _Etape.erreur;
      });
    } catch (_) {
      if (mounted) setState(() => _etape = _Etape.erreur);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rouge = _etape == _Etape.compteARebours || _etape == _Etape.envoi;
    return Scaffold(
      backgroundColor: rouge ? SanadCouleurs.corail : SanadCouleurs.fond,
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          child: switch (_etape) {
            _Etape.compteARebours => _vueCompteARebours(),
            _Etape.envoi => _vueEnvoi(),
            _Etape.envoyee => _vueEnvoyee(),
            _Etape.sansContact => _vueSansContact(),
            _Etape.erreur => _vueErreur(),
          },
        ),
      ),
    );
  }

  // ------------------------------------------------------------------ vues

  Widget _vueCompteARebours() {
    return Padding(
      key: const ValueKey('rebours'),
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Spacer(),
          _OndesAlerte(
            child: Semantics(
              liveRegion: true,
              label: 'Alerte dans $_restant secondes',
              child: Text('$_restant',
                  style: const TextStyle(fontSize: 64, fontWeight: FontWeight.w900)),
            ),
          ),
          const SizedBox(height: 28),
          Text(widget.apresChute ? 'Chute détectée' : 'Alerte d\'urgence',
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          Text(
            widget.apresChute
                ? 'Tout va bien ? Touchez « Annuler ».\nSinon, vos proches reçoivent un SMS.'
                : 'Vos proches vont recevoir un SMS\navec votre position.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const Spacer(),
          SanadButton(
            texte: 'Envoyer maintenant',
            icone: Icons.send,
            couleur: SanadCouleurs.blanc,
            onPressed: _declencher,
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(backgroundColor: SanadCouleurs.corail),
              onPressed: () => context.pop(),
              icon: const Icon(Icons.close),
              label: const Text('Annuler'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _vueEnvoi() {
    Widget etape(String texte, bool? ok) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              SizedBox(
                width: 32,
                height: 32,
                child: ok == null
                    ? const CircularProgressIndicator(strokeWidth: 3, color: SanadCouleurs.noir)
                    : Icon(ok ? Icons.check_circle : Icons.error_outline, size: 32),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(texte, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        );

    return Padding(
      key: const ValueKey('envoi'),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const _OndesAlerte(child: Icon(Icons.notifications_active, size: 56)),
          const SizedBox(height: 32),
          CarteOmbree(
            child: Semantics(
              liveRegion: true,
              child: Column(
                children: [
                  etape(_positionOk == false ? 'Position indisponible (envoi sans)' : 'Position GPS',
                      _positionOk == null ? null : true),
                  etape('Contacts d\'urgence', _contactsOk),
                  etape('Préparation du SMS', _smsOk),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _vueEnvoyee() {
    final heure = _heure == null
        ? ''
        : '${_heure!.hour.toString().padLeft(2, '0')}:${_heure!.minute.toString().padLeft(2, '0')}';
    return ListView(
      key: const ValueKey('envoyee'),
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 12),
        const Center(child: _OndesAlerte(petit: true, child: Icon(Icons.check, size: 56))),
        const SizedBox(height: 20),
        const Center(
          child: Text('Alerte envoyée', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
        ),
        const SizedBox(height: 6),
        Center(
          child: Text(
            _positionOk == true ? 'Avec votre position · $heure' : 'Sans position · $heure',
            style: const TextStyle(fontSize: 17),
          ),
        ),
        const SizedBox(height: 24),
        CarteOmbree(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${_contacts.length} contact(s) prévenu(s)',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              for (final c in _contacts)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFFFDE7D6),
                    child: Text(c.initiale, style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                  title: Text(c.nom),
                  subtitle: Text(c.telephone),
                  trailing: IconButton(
                    tooltip: 'Appeler ${c.nom}',
                    icon: const Icon(Icons.call),
                    onPressed: () => _service.appeler(c.telephone),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        if (_contacts.isNotEmpty)
          SanadButton(
            texte: 'Appeler ${_contacts.first.nom}',
            icone: Icons.call,
            couleur: SanadCouleurs.vert,
            onPressed: () => _service.appeler(_contacts.first.telephone),
          ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => context.go('/accueil'),
            icon: const Icon(Icons.home),
            label: const Text('Retour à l\'accueil'),
          ),
        ),
      ],
    );
  }

  Widget _vueSansContact() => _VueProbleme(
        key: const ValueKey('sansContact'),
        icone: Icons.person_add_alt_1,
        titre: 'Aucun contact d\'urgence',
        texte: 'Ajoutez au moins un proche dans votre profil pour qu\'il reçoive vos alertes.',
        boutonPrincipal: SanadButton(
          texte: 'Appeler le SAMU ($_numeroSamu)',
          icone: Icons.local_hospital,
          couleur: SanadCouleurs.corail,
          onPressed: () => _service.appeler(_numeroSamu),
        ),
        boutonSecondaire: OutlinedButton.icon(
          onPressed: () => context.go('/profil'),
          icon: const Icon(Icons.person),
          label: const Text('Ajouter un contact'),
        ),
      );

  Widget _vueErreur() => _VueProbleme(
        key: const ValueKey('erreur'),
        icone: Icons.sms_failed,
        titre: 'Le SMS n\'a pas pu être préparé',
        texte: 'Réessayez, ou appelez directement les secours.',
        boutonPrincipal: SanadButton(
          texte: 'Réessayer',
          icone: Icons.refresh,
          onPressed: () {
            setState(() {
              _etape = _Etape.compteARebours;
              _positionOk = _contactsOk = _smsOk = null;
            });
            _declencher();
          },
        ),
        boutonSecondaire: OutlinedButton.icon(
          onPressed: () => _service.appeler(_numeroSamu),
          icon: const Icon(Icons.local_hospital),
          label: const Text('Appeler le SAMU ($_numeroSamu)'),
        ),
      );
}

/// Écran de problème (pas de contact, échec d'envoi) avec deux actions.
class _VueProbleme extends StatelessWidget {
  const _VueProbleme({
    super.key,
    required this.icone,
    required this.titre,
    required this.texte,
    required this.boutonPrincipal,
    required this.boutonSecondaire,
  });

  final IconData icone;
  final String titre;
  final String texte;
  final Widget boutonPrincipal;
  final Widget boutonSecondaire;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icone, size: 72),
          const SizedBox(height: 16),
          Text(titre,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          Text(texte, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17)),
          const SizedBox(height: 28),
          boutonPrincipal,
          const SizedBox(height: 12),
          SizedBox(width: double.infinity, child: boutonSecondaire),
        ],
      ),
    );
  }
}

/// Cercles concentriques qui « respirent » autour du contenu (effet d'alerte).
class _OndesAlerte extends StatefulWidget {
  const _OndesAlerte({required this.child, this.petit = false});

  final Widget child;
  final bool petit;

  @override
  State<_OndesAlerte> createState() => _OndesAlerteState();
}

class _OndesAlerteState extends State<_OndesAlerte> with SingleTickerProviderStateMixin {
  late final AnimationController _anim =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))
        ..repeat(reverse: true);

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.petit ? 110.0 : 140.0;
    return SizedBox(
      width: base * 1.9,
      height: base * 1.9,
      child: AnimatedBuilder(
        animation: _anim,
        builder: (context, child) => Stack(
          alignment: Alignment.center,
          children: [
            for (final (facteur, opacite) in [(1.9, 0.18), (1.5, 0.3)])
              Container(
                width: base * (facteur - 0.08 + 0.08 * _anim.value),
                height: base * (facteur - 0.08 + 0.08 * _anim.value),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: SanadCouleurs.blanc.withValues(alpha: opacite),
                  border: Border.all(color: SanadCouleurs.noir.withValues(alpha: 0.35), width: 2),
                ),
              ),
            Container(
              width: base,
              height: base,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: SanadCouleurs.blanc,
                border: Border.fromBorderSide(BorderSide(color: SanadCouleurs.noir, width: 3)),
                boxShadow: [BoxShadow(color: SanadCouleurs.noir, offset: Offset(4, 4))],
              ),
              child: child,
            ),
          ],
        ),
        child: widget.child,
      ),
    );
  }
}
