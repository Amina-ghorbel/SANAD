import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../services/detection_chute.dart';

/// Entoure les pages de la personne aidée : si une chute est détectée,
/// l'écran d'alerte s'ouvre tout seul avec un compte à rebours plus long
/// (la personne peut annuler si tout va bien).
class SurveillanceChute extends StatefulWidget {
  const SurveillanceChute({super.key, required this.child, this.active = true});

  final Widget child;
  final bool active;

  @override
  State<SurveillanceChute> createState() => _SurveillanceChuteState();
}

class _SurveillanceChuteState extends State<SurveillanceChute> with WidgetsBindingObserver {
  final _detection = DetectionChute();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _mettreAJour();
  }

  @override
  void didUpdateWidget(SurveillanceChute ancien) {
    super.didUpdateWidget(ancien);
    _mettreAJour();
  }

  // Économie de batterie : pas de capteur quand l'application est en arrière-plan.
  @override
  void didChangeAppLifecycleState(AppLifecycleState etat) {
    if (etat == AppLifecycleState.resumed) {
      _mettreAJour();
    } else {
      _detection.arreter();
    }
  }

  void _mettreAJour() {
    if (widget.active) {
      _detection.demarrer(_surChute);
    } else {
      _detection.arreter();
    }
  }

  void _surChute() {
    if (!mounted) return;
    final routeur = GoRouter.of(context);
    // Déjà sur l'écran d'alerte : rien à faire.
    if (routeur.routerDelegate.currentConfiguration.uri.path == '/urgence') return;
    routeur.push('/urgence?chute=1');
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _detection.arreter();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
