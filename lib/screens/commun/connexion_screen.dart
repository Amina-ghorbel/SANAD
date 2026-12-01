import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/numero_telephone.dart';
import '../../models/utilisateur.dart';
import '../../services/auth_service.dart';
import '../../services/utilisateur_service.dart';
import '../../theme.dart';
import '../../widgets/sanad_button.dart';

/// Connexion par SMS (maquette s01) : la personne saisit son numéro.
///
/// Si elle est déjà connectée, on lit son rôle et on la redirige directement.
class ConnexionScreen extends StatefulWidget {
  const ConnexionScreen({super.key, this.auth, this.utilisateurs});

  /// Remplaçables dans les tests.
  final AuthService? auth;
  final UtilisateurService? utilisateurs;

  @override
  State<ConnexionScreen> createState() => _ConnexionScreenState();
}

class _ConnexionScreenState extends State<ConnexionScreen> {
  late final _auth = widget.auth ?? AuthService();
  late final _utilisateurs = widget.utilisateurs ?? UtilisateurService();
  final _numero = TextEditingController();

  String? _erreur;
  bool _reprise = false; // true pendant la reprise d'une session
  bool _repriseEchouee = false;

  @override
  void initState() {
    super.initState();
    if (_auth.session != null) {
      _reprise = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _reprendreSession());
    }
  }

  @override
  void dispose() {
    _numero.dispose();
    super.dispose();
  }

  /// REDIRECTION SELON LE RÔLE pour une personne déjà connectée.
  Future<void> _reprendreSession() async {
    setState(() {
      _reprise = true;
      _repriseEchouee = false;
    });
    try {
      final profil = await _utilisateurs.lire(_auth.session!.uid);
      if (!mounted) return;
      // Sans profil, l'écran /code affiche le choix du profil.
      context.go(profil?.role.accueil ?? '/code');
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _reprise = false;
        _repriseEchouee = true;
      });
    }
  }

  Future<void> _deconnecter() async {
    await _auth.deconnecter();
    if (mounted) setState(() => _repriseEchouee = false);
  }

  void _continuer() {
    final numero = normaliserTelephone(_numero.text);
    if (numero == null) {
      setState(() => _erreur = 'Entrez un numéro valide, par exemple 98 123 412.');
      return;
    }
    setState(() => _erreur = null);
    // push : le bouton « retour » permet de corriger le numéro.
    context.push('/code', extra: numero);
  }

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: _reprise
            ? const Center(
                child: CircularProgressIndicator(
                    color: SanadCouleurs.noir, semanticsLabel: 'Connexion en cours'),
              )
            : ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const SizedBox(height: 24),
                  const _Logo(),
                  const SizedBox(height: 32),
                  if (_repriseEchouee) ..._vueRepriseEchouee(textes) else ..._vueNumero(textes),
                  // Visible seulement pendant le développement, jamais dans l'APK final.
                  if (kDebugMode) const _ModeDemo(),
                ],
              ),
      ),
    );
  }

  List<Widget> _vueRepriseEchouee(TextTheme textes) => [
        Text('Impossible de charger votre profil. Vérifiez votre connexion Internet.',
            textAlign: TextAlign.center, style: textes.bodyLarge),
        const SizedBox(height: 20),
        SanadButton(texte: 'Réessayer', icone: Icons.refresh, onPressed: _reprendreSession),
        const SizedBox(height: 12),
        SanadButton(
          texte: 'Se déconnecter',
          icone: Icons.logout,
          couleur: SanadCouleurs.blanc,
          onPressed: _deconnecter,
        ),
      ];

  List<Widget> _vueNumero(TextTheme textes) => [
        Semantics(
          header: true,
          child: Text('Votre numéro de téléphone', style: textes.titleLarge),
        ),
        const SizedBox(height: 8),
        const Text('Nous vous envoyons un code par SMS. Pas de mot de passe.'),
        const SizedBox(height: 16),
        TextField(
          controller: _numero,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.telephoneNumber],
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d+ ]'))],
          style: textes.titleLarge,
          onSubmitted: (_) => _continuer(),
          decoration: InputDecoration(
            labelText: 'Numéro de téléphone',
            hintText: '98 123 412',
            helperText: 'Tunisie : 8 chiffres. Autre pays : commencez par +',
            helperMaxLines: 2,
            errorText: _erreur,
            errorMaxLines: 2,
            prefixIcon: const Icon(Icons.phone),
          ),
        ),
        const SizedBox(height: 20),
        SanadButton(texte: 'Recevoir le code', icone: Icons.sms, onPressed: _continuer),
      ];
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            color: SanadCouleurs.orange,
            shape: BoxShape.circle,
            border: Border.all(color: SanadCouleurs.noir, width: 3),
            boxShadow: const [BoxShadow(color: SanadCouleurs.noir, offset: Offset(4, 4))],
          ),
          child: const Icon(Icons.volunteer_activism, size: 48),
        ),
        const SizedBox(height: 16),
        Text('SANAD', style: Theme.of(context).textTheme.headlineMedium),
        const Text('Déclarer un besoin, être aidé, suivre sa santé.',
            textAlign: TextAlign.center),
      ],
    );
  }
}

/// PROVISOIRE : permet à l'équipe de tester les 3 interfaces sans SMS, avec les
/// identifiants de demo.dart. À supprimer en même temps que demo.dart.
class _ModeDemo extends StatelessWidget {
  const _ModeDemo();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 32),
      child: ExpansionTile(
        leading: const Icon(Icons.developer_mode),
        title: const Text('Mode démo (développement)'),
        shape: const Border(),
        children: [
          for (final role in Role.values)
            ListTile(
              minTileHeight: SanadMesures.zoneTactileMin,
              leading: const Icon(Icons.arrow_forward),
              title: Text('Démo : ${role.libelle}'),
              onTap: () => context.go(role.accueil),
            ),
        ],
      ),
    );
  }
}
