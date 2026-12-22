import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

/// Traduit une erreur technique (Firebase, réseau…) en phrase compréhensible.
/// Le détail technique n'est jamais montré à la personne.
String messageErreur(Object? erreur) {
  if (erreur is TimeoutException) {
    return 'Le réseau est trop lent. Réessayez dans un instant.';
  }
  final code = erreur is FirebaseException ? erreur.code : '$erreur';
  if (code.contains('permission-denied')) {
    return "Vous n'avez pas accès à cette information, ou elle n'est plus disponible.";
  }
  if (code.contains('unavailable') || code.contains('network')) {
    return 'Pas de connexion Internet. Vos données seront envoyées dès le retour du réseau.';
  }
  if (code.contains('not-found')) return 'Élément introuvable : il a peut-être été supprimé.';
  if (erreur is StateError) return erreur.message;
  return 'Une erreur est survenue. Réessayez.';
}

/// Écran d'erreur centré, avec une action « Réessayer » facultative.
class EtatErreur extends StatelessWidget {
  const EtatErreur(this.erreur, {super.key, this.onReessayer});

  final Object? erreur;
  final VoidCallback? onReessayer;

  @override
  Widget build(BuildContext context) {
    final refuse = '$erreur'.contains('permission-denied');
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Semantics(
          liveRegion: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(refuse ? Icons.lock_outline : Icons.cloud_off, size: 44),
              const SizedBox(height: 12),
              Text(messageErreur(erreur),
                  textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
              if (onReessayer != null) ...[
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: onReessayer,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Réessayer'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
