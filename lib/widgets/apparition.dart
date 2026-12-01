import 'package:material_ui/material_ui.dart';

/// Fait apparaître son contenu en fondu + léger glissement vers le haut,
/// après un [delai]. Utilisé pour l'arrivée « en cascade » des éléments.
///
/// Respecte le réglage Android « Supprimer les animations » (accessibilité).
class Apparition extends StatefulWidget {
  const Apparition({super.key, required this.child, this.delai = Duration.zero});

  final Widget child;
  final Duration delai;

  @override
  State<Apparition> createState() => _ApparitionState();
}

class _ApparitionState extends State<Apparition> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(widget.delai, () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return AnimatedOpacity(
      opacity: _visible ? 1 : 0,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOut,
      child: AnimatedSlide(
        offset: _visible ? Offset.zero : const Offset(0, 0.12),
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
