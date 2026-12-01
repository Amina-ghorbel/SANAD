import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Bouton SANAD : toujours une icône ET un texte (règle d'accessibilité).
///
/// Par défaut jaune (action principale). Passer [couleur] pour un autre usage,
/// par exemple `SanadCouleurs.vert` pour valider.
///
/// Si [onPressed] vaut null, le bouton est désactivé (grisé).
class SanadButton extends StatelessWidget {
  const SanadButton({
    super.key,
    required this.texte,
    required this.icone,
    required this.onPressed,
    this.couleur = SanadCouleurs.jaune,
    this.pleineLargeur = true,
  });

  final String texte;
  final IconData icone;
  final VoidCallback? onPressed;
  final Color couleur;

  /// true : le bouton prend toute la largeur disponible.
  final bool pleineLargeur;

  @override
  Widget build(BuildContext context) {
    final bouton = FilledButton.icon(
      onPressed: onPressed,
      // Le style de base vient du thème ; on ne change que la couleur de fond.
      style: FilledButton.styleFrom(backgroundColor: couleur),
      icon: Icon(icone, size: 26),
      label: Text(texte),
    );

    return pleineLargeur ? SizedBox(width: double.infinity, child: bouton) : bouton;
  }
}
