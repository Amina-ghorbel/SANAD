import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Carte SANAD : fond (blanc par défaut), contour noir 2 px, coins arrondis 16 px.
///
/// Si [onTap] est fourni, la carte devient cliquable (effet d'appui + annonce
/// « bouton » pour TalkBack).
///
/// Exemple :
/// ```dart
/// SanadCard(
///   couleur: SanadCouleurs.vert,
///   onTap: () => context.go('/sante'),
///   child: const Text('Mes traitements'),
/// )
/// ```
class SanadCard extends StatelessWidget {
  const SanadCard({
    super.key,
    required this.child,
    this.couleur = SanadCouleurs.blanc,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.descriptionTalkBack,
  });

  final Widget child;
  final Color couleur;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  /// Texte lu par TalkBack à la place du contenu (optionnel).
  final String? descriptionTalkBack;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      label: descriptionTalkBack,
      // Si on fournit une description, on cache le détail du contenu à TalkBack
      // pour qu'il ne lise pas deux fois la même chose.
      excludeSemantics: descriptionTalkBack != null,
      child: Material(
        color: couleur,
        shape: RoundedRectangleBorder(
          borderRadius: SanadMesures.bordure,
          side: SanadMesures.cote,
        ),
        clipBehavior: Clip.antiAlias, // l'effet d'appui respecte les coins arrondis
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
