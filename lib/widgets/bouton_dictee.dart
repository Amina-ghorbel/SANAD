
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../theme.dart';

/// Bouton « Dicter ma demande » : écoute la voix et renvoie le texte reconnu
/// en direct, mot après mot, via [onTexte].
///
/// Pensé pour l'accessibilité : un seul gros bouton, des ondes animées pendant
/// l'écoute, et un libellé qui change pour TalkBack.
class BoutonDictee extends StatefulWidget {
  const BoutonDictee({
    super.key,
    required this.onTexte,
    this.demarrerAuto = false,
    this.onFin,
  });

  final ValueChanged<String> onTexte;

  /// Appelé quand l'écoute s'arrête (silence ou appui) : l'assistant IA
  /// peut alors analyser la phrase complète.
  final VoidCallback? onFin;

  /// true : l'écoute démarre dès l'ouverture de l'écran.
  final bool demarrerAuto;

  @override
  State<BoutonDictee> createState() => _BoutonDicteeState();
}

class _BoutonDicteeState extends State<BoutonDictee> {
  final _reconnaissance = SpeechToText();
  bool _disponible = false;
  bool _ecoute = false;

  @override
  void initState() {
    super.initState();
    _initialiser();
  }

  Future<void> _initialiser() async {
    // Demande la permission micro et prépare le moteur de reconnaissance.
    final ok = await _reconnaissance.initialize(
      onStatus: (statut) {
        if (mounted) {
          setState(() => _ecoute = _reconnaissance.isListening);
        }
        if (statut == 'done') widget.onFin?.call(); // fin de la dictée
      },
      onError: (_) {
        if (mounted) setState(() => _ecoute = false);
      },
    );

    if (!mounted) return;

    setState(() => _disponible = ok);

    if (ok && widget.demarrerAuto) {
      _basculer();
    }
  }

  Future<void> _basculer() async {
    if (!_disponible) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'La dictée n\'est pas disponible : vérifiez l\'autorisation du micro.',
          ),
        ),
      );
      return;
    }

    HapticFeedback.selectionClick();

    if (_reconnaissance.isListening) {
      await _reconnaissance.stop();

      if (mounted) {
        setState(() => _ecoute = false);
      }

      return;
    }

    setState(() => _ecoute = true);

    await _reconnaissance.listen(
      onResult: (resultat) {
        widget.onTexte(resultat.recognizedWords);
      },
      listenOptions: SpeechListenOptions(
        localeId: 'fr_FR',
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 4),
      ),
    );
  }

  @override
  void dispose() {
    _reconnaissance.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: _ecoute
          ? 'Arrêter la dictée'
          : 'Dicter ma demande à la voix',
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        decoration: BoxDecoration(
          color: _ecoute
              ? SanadCouleurs.corail
              : SanadCouleurs.violet,
          borderRadius: SanadMesures.bordure,
          border: Border.all(
            color: SanadCouleurs.noir,
            width: SanadMesures.contour,
          ),
          boxShadow: const [
            BoxShadow(
              color: SanadCouleurs.noir,
              offset: Offset(3, 3),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: _basculer,
            borderRadius: SanadMesures.bordure,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              child: Row(
                children: [
                  Icon(
                    _ecoute ? Icons.stop_circle : Icons.mic,
                    size: 30,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _ecoute
                          ? 'Je vous écoute… (appuyez pour arrêter)'
                          : 'Dicter ma demande',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (_ecoute) const OndesVoix(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Petites barres qui bougent comme une onde sonore pendant l'écoute.
class OndesVoix extends StatefulWidget {
  const OndesVoix({
    super.key,
    this.couleur = SanadCouleurs.noir,
  });

  final Color couleur;

  @override
  State<OndesVoix> createState() => _OndesVoixState();
}

class _OndesVoixState extends State<OndesVoix>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 5; i++)
            Container(
              width: 4,
              // Chaque barre suit une sinusoïde décalée.
              height: 8 +
                  16 *
                      (0.5 +
                          0.5 *
                              math.sin(
                                2 * math.pi * (_anim.value + i * 0.18),
                              )),
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              decoration: BoxDecoration(
                color: widget.couleur,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
        ],
      ),
    );
  }
}
