import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Bouton URGENCE (corail), visible sur les écrans de la personne aidée.
///
/// Ce widget ne fait que l'affichage : l'action (confirmation, envoi du SMS,
/// mise à jour Firestore) est passée dans [onPressed] et reste à écrire par vous.
class UrgenceButton extends StatelessWidget {
  const UrgenceButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Urgence. Envoie une alerte par SMS à vos proches.',
      excludeSemantics: true,
      child: SizedBox(
        height: 64,
        child: FilledButton.icon(
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: SanadCouleurs.corail,
            foregroundColor: SanadCouleurs.noir,
            padding: const EdgeInsets.symmetric(horizontal: 24),
          ),
          icon: const Icon(Icons.sos, size: 30),
          label: const Text(
            'URGENCE',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 1),
          ),
        ),
      ),
    );
  }
}
