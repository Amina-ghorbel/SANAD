import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Carte « signature » des maquettes SANAD : contour noir 2 px, coins arrondis
/// et ombre noire DÉCALÉE (sans flou), qui donne un effet de relief net.
///
/// Quand elle est cliquable ([onTap]), elle « s'enfonce » sous le doigt :
/// la carte glisse sur son ombre, comme un vrai bouton physique.
class CarteOmbree extends StatefulWidget {
  const CarteOmbree({
    super.key,
    required this.child,
    this.couleur = SanadCouleurs.blanc,
    this.degrade,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.rayon = 20,
    this.decalage = 3,
    this.descriptionTalkBack,
  });

  final Widget child;
  final Color couleur;

  /// Dégradé optionnel (remplace [couleur]).
  final Gradient? degrade;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double rayon;

  /// Taille du décalage de l'ombre, en pixels.
  final double decalage;
  final String? descriptionTalkBack;

  @override
  State<CarteOmbree> createState() => _CarteOmbreeState();
}

class _CarteOmbreeState extends State<CarteOmbree> {
  bool _appuyee = false;

  void _appui(bool valeur) {
    if (widget.onTap == null || _appuyee == valeur) return;
    setState(() => _appuyee = valeur);
  }

  @override
  Widget build(BuildContext context) {
    final bord = BorderRadius.circular(widget.rayon);
    final d = _appuyee ? 0.0 : widget.decalage;

    return Semantics(
      button: widget.onTap != null,
      label: widget.descriptionTalkBack,
      excludeSemantics: widget.descriptionTalkBack != null,
      // Listener : détecte le doigt posé / levé sans gêner l'InkWell.
      child: Listener(
        onPointerDown: (_) => _appui(true),
        onPointerUp: (_) => _appui(false),
        onPointerCancel: (_) => _appui(false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          curve: Curves.easeOut,
          // La carte se décale vers son ombre quand on appuie.
          transform: Matrix4.translationValues(widget.decalage - d, widget.decalage - d, 0),
          decoration: BoxDecoration(
            color: widget.degrade == null ? widget.couleur : null,
            gradient: widget.degrade,
            borderRadius: bord,
            border: Border.all(color: SanadCouleurs.noir, width: SanadMesures.contour),
            boxShadow: [BoxShadow(color: SanadCouleurs.noir, offset: Offset(d, d))],
          ),
          child: Material(
            type: MaterialType.transparency,
            borderRadius: bord,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: widget.onTap == null
                  ? null
                  : () {
                      HapticFeedback.lightImpact(); // petite vibration de confirmation
                      widget.onTap!();
                    },
              borderRadius: bord,
              child: Padding(padding: widget.padding, child: widget.child),
            ),
          ),
        ),
      ),
    );
  }
}
