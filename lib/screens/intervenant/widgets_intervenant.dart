// Petits composants locaux (accessibilité : icône toujours + texte, cibles >= 48 dp).
// Style aligné sur la maquette « Mission » : boutons arrondis, contour noir, puce de statut.
import 'package:material_ui/material_ui.dart';

import '../../models/besoin.dart';
import '../../theme.dart';
import '../../widgets/categorie_visuel.dart';

const kStatutLibelle = {
  'enAttente': 'En attente',
  'accepte': 'Acceptée',
  'enCours': 'En cours',
  'termine': 'Terminée',
};

const kStatutIcone = {
  'enAttente': Icons.hourglass_empty,
  'accepte': Icons.check_circle_outline,
  'enCours': Icons.directions_run,
  'termine': Icons.done_all,
};

/// Icône / couleur d'une catégorie stockée en texte dans Firestore.
IconData iconeCategorie(String nom) =>
    Categorie.values.asNameMap()[nom]?.icone ?? Icons.volunteer_activism;

Color couleurCategorie(String nom) =>
    Categorie.values.asNameMap()[nom]?.couleurClaire ?? const Color(0xFFFFF3C4);

/// Puce de statut : contour fin, fond transparent, icône + texte (maquette).
class StatutPuce extends StatelessWidget {
  const StatutPuce(this.statut, {super.key});
  final String statut;

  @override
  Widget build(BuildContext context) => Chip(
        avatar: Icon(kStatutIcone[statut] ?? Icons.help_outline, size: 24),
        label: Text(kStatutLibelle[statut] ?? statut,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
        backgroundColor: Colors.transparent,
        side: const BorderSide(color: Color(0xFF8C8279), width: 1.5),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      );
}

const _rayonBouton = 28.0;

/// Gros bouton jaune (action principale).
class BoutonLarge extends StatelessWidget {
  const BoutonLarge({
    super.key,
    required this.icone,
    required this.texte,
    required this.onPressed,
  });
  final IconData icone;
  final String texte;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: SanadMesures.hauteurBouton,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(_rayonBouton),
              side: const BorderSide(color: SanadCouleurs.noir, width: 2.5),
            ),
          ),
          onPressed: onPressed,
          icon: Icon(icone, size: 28),
          label: Text(texte,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        ),
      );
}

/// Bouton secondaire (fond blanc, contour noir) : Photo, Galerie…
class BoutonContour extends StatelessWidget {
  const BoutonContour({
    super.key,
    required this.icone,
    required this.texte,
    required this.onPressed,
  });
  final IconData icone;
  final String texte;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: SanadMesures.hauteurBouton,
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(_rayonBouton),
              side: const BorderSide(color: SanadCouleurs.noir, width: 2.5),
            ),
            side: const BorderSide(color: SanadCouleurs.noir, width: 2.5),
          ),
          onPressed: onPressed,
          icon: Icon(icone, size: 26),
          label: Text(texte,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        ),
      );
}

/// Message d'erreur lisible (cas fréquent : règles Firestore qui refusent l'accès).
class ErreurFirestore extends StatelessWidget {
  const ErreurFirestore(this.erreur, {super.key});
  final Object? erreur;

  @override
  Widget build(BuildContext context) {
    final refuse = '$erreur'.contains('permission-denied');
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(refuse ? Icons.lock_outline : Icons.error_outline, size: 40),
            const SizedBox(height: 12),
            Text(
              refuse
                  ? "Accès refusé par Firestore.\nPubliez les règles du fichier firestore.rules "
                      "(console Firebase → Firestore → Règles)."
                  : 'Erreur : $erreur',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

void afficherMessage(BuildContext context, String msg) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
