import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/utilisateur.dart';
import '../../services/auth_service.dart';
import '../../services/utilisateur_service.dart';
import '../../theme.dart';
import '../../widgets/sanad_button.dart';
import '../../widgets/sanad_card.dart';

/// Les états de l'écran (machine à états).
enum _Etape { saisieCode, chargementProfil, erreurProfil, choixProfil }

/// Code et choix du profil (maquette s02).
///
/// 1. Envoie le SMS puis vérifie le code (AuthService).
/// 2. Lit utilisateurs/{uid} :
///      - le document existe  -> redirection selon le rôle ;
///      - sinon               -> nom + choix du profil, puis création.
class CodeScreen extends StatefulWidget {
  const CodeScreen({super.key, this.telephone, this.auth, this.utilisateurs});

  /// Numéro au format international. null si la personne est déjà connectée
  /// mais n'a pas encore de profil.
  final String? telephone;
  final AuthService? auth;
  final UtilisateurService? utilisateurs;

  @override
  State<CodeScreen> createState() => _CodeScreenState();
}

class _CodeScreenState extends State<CodeScreen> {
  late final _auth = widget.auth ?? AuthService();
  late final _utilisateurs = widget.utilisateurs ?? UtilisateurService();

  final _code = TextEditingController();
  final _nom = TextEditingController();
  final _specialite = TextEditingController();

  _Etape _etape = _Etape.saisieCode;
  Session? _session;
  Role? _role;
  String? _erreur;

  String? _verificationId; // null tant que le SMS n'est pas parti
  int? _jetonRenvoi;
  bool _envoiEnCours = false;
  bool _validationEnCours = false;
  bool _enregistrement = false;

  @override
  void initState() {
    super.initState();
    if (widget.telephone != null) {
      _envoyerCode();
    } else if (_auth.session != null) {
      _session = _auth.session;
      _etape = _Etape.chargementProfil;
      WidgetsBinding.instance.addPostFrameCallback((_) => _chargerProfil());
    } else {
      // Ni numéro ni session : on repart de la connexion.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go('/connexion');
      });
    }
  }

  @override
  void dispose() {
    _code.dispose();
    _nom.dispose();
    _specialite.dispose();
    super.dispose();
  }

  // ------------------------------------------------- 1. envoi et vérification

  void _envoyerCode() {
    _envoiEnCours = true;
    _erreur = null;
    _auth.envoyerCode(
      telephone: widget.telephone!,
      jetonRenvoi: _jetonRenvoi,
      codeEnvoye: (verificationId, jeton) {
        if (!mounted) return;
        setState(() {
          _verificationId = verificationId;
          _jetonRenvoi = jeton;
          _envoiEnCours = false;
        });
      },
      // Android a lu le SMS tout seul : on passe directement au profil.
      connecte: _apresConnexion,
      echec: (e) {
        if (!mounted || _session != null) return;
        setState(() {
          _erreur = e.message;
          _envoiEnCours = false;
        });
      },
      delaiDepasse: (verificationId) => _verificationId = verificationId,
    );
  }

  Future<void> _validerCode() async {
    final id = _verificationId;
    if (id == null || _validationEnCours) return;
    if (_code.text.length != 6) {
      setState(() => _erreur = 'Le code contient 6 chiffres.');
      return;
    }
    setState(() {
      _validationEnCours = true;
      _erreur = null;
    });
    try {
      _apresConnexion(await _auth.validerCode(id, _code.text));
    } on ErreurConnexion catch (e) {
      // La vérification automatique a pu réussir entre-temps.
      if (mounted && _session == null) setState(() => _erreur = e.message);
    } finally {
      if (mounted) setState(() => _validationEnCours = false);
    }
  }

  void _apresConnexion(Session session) {
    if (!mounted || _session != null) return; // déjà traité
    _session = session;
    _chargerProfil();
  }

  // ------------------------------------------------ 2. profil et redirection

  Future<void> _chargerProfil() async {
    setState(() {
      _etape = _Etape.chargementProfil;
      _erreur = null;
    });
    try {
      final profil = await _utilisateurs.lire(_session!.uid);
      if (!mounted) return;
      if (profil != null) {
        context.go(profil.role.accueil); // REDIRECTION SELON LE RÔLE
      } else {
        setState(() => _etape = _Etape.choixProfil);
      }
    } catch (_) {
      if (mounted) setState(() => _etape = _Etape.erreurProfil);
    }
  }

  Future<void> _creerProfil() async {
    final nom = _nom.text.trim();
    final role = _role;
    final specialite = _specialite.text.trim();
    final String? probleme = nom.isEmpty
        ? 'Entrez votre nom.'
        : role == null
            ? 'Choisissez votre profil.'
            : role == Role.professionnel && specialite.isEmpty
                ? 'Entrez votre spécialité.'
                : null;
    if (probleme != null) {
      setState(() => _erreur = probleme);
      return;
    }
    setState(() {
      _enregistrement = true;
      _erreur = null;
    });
    try {
      final profil = await _utilisateurs
          .creer(Utilisateur(
            uid: _session!.uid,
            nom: nom,
            telephone: _session!.telephone,
            role: role!,
            specialite: role == Role.professionnel ? specialite : null,
          ))
          .timeout(const Duration(seconds: 15));
      if (mounted) context.go(profil.role.accueil);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _enregistrement = false;
        _erreur = 'Enregistrement impossible. Vérifiez votre connexion.';
      });
    }
  }

  Future<void> _deconnecter() async {
    await _auth.deconnecter();
    if (mounted) context.go('/connexion');
  }

  // ------------------------------------------------------------------ vues

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_etape == _Etape.choixProfil ? 'Votre profil' : 'Code reçu par SMS'),
      ),
      body: SafeArea(
        child: switch (_etape) {
          _Etape.saisieCode => _vueCode(),
          _Etape.chargementProfil => const Center(
              child: CircularProgressIndicator(
                  color: SanadCouleurs.noir, semanticsLabel: 'Chargement du profil'),
            ),
          _Etape.erreurProfil => _vueErreurProfil(),
          _Etape.choixProfil => _vueChoixProfil(),
        },
      ),
    );
  }

  Widget _message(String texte) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Semantics(
          liveRegion: true, // TalkBack lit l'erreur dès qu'elle apparaît
          child: Row(
            children: [
              const Icon(Icons.error_outline),
              const SizedBox(width: 8),
              Expanded(
                child: Text(texte, style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      );

  Widget _vueCode() {
    final textes = Theme.of(context).textTheme;
    final codeParti = _verificationId != null;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            codeParti
                ? 'Code envoyé au ${widget.telephone}'
                : _envoiEnCours
                    ? 'Envoi du code au ${widget.telephone}…'
                    : 'Le code n\'a pas été envoyé au ${widget.telephone}',
            style: textes.bodyLarge,
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _code,
          enabled: codeParti,
          keyboardType: TextInputType.number,
          autofillHints: const [AutofillHints.oneTimeCode],
          textAlign: TextAlign.center,
          maxLength: 6,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: textes.headlineMedium?.copyWith(letterSpacing: 8),
          onSubmitted: (_) => _validerCode(),
          decoration: const InputDecoration(labelText: 'Code à 6 chiffres'),
        ),
        if (_erreur != null) _message(_erreur!),
        const SizedBox(height: 16),
        SanadButton(
          texte: _validationEnCours ? 'Vérification…' : 'Valider le code',
          icone: Icons.check,
          couleur: SanadCouleurs.vert,
          onPressed: codeParti && !_validationEnCours ? _validerCode : null,
        ),
        const SizedBox(height: 12),
        SanadButton(
          texte: 'Renvoyer le code',
          icone: Icons.refresh,
          couleur: SanadCouleurs.blanc,
          onPressed: _envoiEnCours ? null : () => setState(_envoyerCode),
        ),
      ],
    );
  }

  Widget _vueErreurProfil() => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text('Impossible de charger votre profil. Vérifiez votre connexion Internet.'),
          const SizedBox(height: 20),
          SanadButton(texte: 'Réessayer', icone: Icons.refresh, onPressed: _chargerProfil),
          const SizedBox(height: 12),
          SanadButton(
            texte: 'Se déconnecter',
            icone: Icons.logout,
            couleur: SanadCouleurs.blanc,
            onPressed: _deconnecter,
          ),
        ],
      );

  Widget _vueChoixProfil() {
    final textes = Theme.of(context).textTheme;
    const visuels = {
      Role.personne: (Icons.accessible_forward, SanadCouleurs.orange),
      Role.intervenant: (Icons.handshake, SanadCouleurs.corail),
      Role.professionnel: (Icons.medical_services, SanadCouleurs.vert),
    };
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        TextField(
          controller: _nom,
          textCapitalization: TextCapitalization.words,
          autofillHints: const [AutofillHints.name],
          decoration: const InputDecoration(
              labelText: 'Votre nom', prefixIcon: Icon(Icons.person)),
        ),
        const SizedBox(height: 20),
        Semantics(header: true, child: Text('Je suis…', style: textes.titleLarge)),
        const SizedBox(height: 12),
        for (final role in Role.values) ...[
          Semantics(
            selected: _role == role,
            child: SanadCard(
              couleur: _role == role ? visuels[role]!.$2 : SanadCouleurs.blanc,
              onTap: () => setState(() => _role = role),
              child: Row(
                children: [
                  Icon(visuels[role]!.$1, size: 32),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(role.libelle, style: textes.titleMedium),
                        Text(role.explication),
                      ],
                    ),
                  ),
                  // La sélection ne repose pas seulement sur la couleur.
                  Icon(_role == role ? Icons.check_circle : Icons.radio_button_unchecked),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (_role == Role.professionnel)
          TextField(
            controller: _specialite,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
                labelText: 'Votre spécialité', prefixIcon: Icon(Icons.badge)),
          ),
        if (_erreur != null) _message(_erreur!),
        const SizedBox(height: 20),
        SanadButton(
          texte: _enregistrement ? 'Enregistrement…' : 'Créer mon profil',
          icone: Icons.check,
          couleur: SanadCouleurs.vert,
          onPressed: _enregistrement ? null : _creerProfil,
        ),
      ],
    );
  }
}
