import 'package:material_ui/material_ui.dart';

import '../models/rendez_vous.dart';
import '../models/traitement.dart';
import '../theme.dart';
import 'sanad_card.dart';

String deuxChiffres(int n) => n.toString().padLeft(2, '0');

/// 12/09/2026
String formaterDate(DateTime d) =>
    '${deuxChiffres(d.day)}/${deuxChiffres(d.month)}/${d.year}';

/// 14:30
String formaterHeure(DateTime d) => '${deuxChiffres(d.hour)}:${deuxChiffres(d.minute)}';

const _moisCourts = [
  'janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin',
  'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.',
];

String moisCourt(DateTime d) => _moisCourts[d.month - 1];

/// « Aujourd'hui », « Demain » ou la date.
String libelleJour(DateTime quand, DateTime maintenant) {
  final jour = DateTime(quand.year, quand.month, quand.day);
  final aujourdhui = DateTime(maintenant.year, maintenant.month, maintenant.day);
  final ecart = jour.difference(aujourdhui).inDays;
  if (ecart == 0) return 'Aujourd\'hui';
  if (ecart == 1) return 'Demain';
  return formaterDate(quand);
}

/// Une carte de traitement. [onSupprimer] : bouton corbeille (patient seulement).
class CarteTraitement extends StatelessWidget {
  const CarteTraitement({super.key, required this.traitement, this.onSupprimer});

  final Traitement traitement;
  final VoidCallback? onSupprimer;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    final t = traitement;
    return SanadCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 24,
            backgroundColor: SanadCouleurs.fond,
            foregroundColor: SanadCouleurs.noir,
            child: Icon(Icons.medication),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.medicament, style: textes.titleMedium),
                Text(t.posologie),
                if (t.heuresRappel.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(
                      children: [
                        const Icon(Icons.alarm, size: 20),
                        const SizedBox(width: 6),
                        Expanded(child: Text('Rappels : ${t.heuresRappel.join(' · ')}')),
                      ],
                    ),
                  ),
                Text(
                  t.dateFin == null
                      ? 'Depuis le ${formaterDate(t.dateDebut)}'
                      : 'Du ${formaterDate(t.dateDebut)} au ${formaterDate(t.dateFin!)}',
                ),
              ],
            ),
          ),
          if (onSupprimer != null)
            IconButton(
              tooltip: 'Supprimer ${t.medicament}',
              onPressed: onSupprimer,
              icon: const Icon(Icons.delete),
            ),
        ],
      ),
    );
  }
}

/// Une carte de rendez-vous : pastille « jour + mois », motif, lieu et heure.
class CarteRendezVous extends StatelessWidget {
  const CarteRendezVous({
    super.key,
    required this.rdv,
    this.passe = false,
    this.onSupprimer,
  });

  final RendezVous rdv;

  /// true : rendez-vous déjà passé (affiché en gris clair).
  final bool passe;
  final VoidCallback? onSupprimer;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return SanadCard(
      couleur: passe ? SanadCouleurs.fond : SanadCouleurs.blanc,
      padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
      child: Row(
        children: [
          Container(
            width: 56,
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: SanadCouleurs.violet,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: SanadCouleurs.noir, width: SanadMesures.contour),
            ),
            child: Column(
              children: [
                Text(moisCourt(rdv.dateHeure)),
                Text('${rdv.dateHeure.day}', style: textes.titleLarge),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(rdv.motif, style: textes.titleMedium),
                Text('${formaterHeure(rdv.dateHeure)} · ${rdv.lieu}'),
                if (passe) const Text('Rendez-vous passé'),
              ],
            ),
          ),
          if (onSupprimer != null)
            IconButton(
              tooltip: 'Supprimer le rendez-vous ${rdv.motif}',
              onPressed: onSupprimer,
              icon: const Icon(Icons.delete),
            ),
        ],
      ),
    );
  }
}

/// Message centré (liste vide, erreur…) dans une carte, avec icône + texte.
class MessageCarte extends StatelessWidget {
  const MessageCarte({super.key, required this.icone, required this.texte});

  final IconData icone;
  final String texte;

  @override
  Widget build(BuildContext context) => SanadCard(
        child: Row(
          children: [
            Icon(icone, size: 28),
            const SizedBox(width: 14),
            Expanded(child: Text(texte)),
          ],
        ),
      );
}

/// Carte d'en-tête (nom + quelques lignes), par exemple le patient dans son dossier.
class MessageCarteTitre extends StatelessWidget {
  const MessageCarteTitre({
    super.key,
    required this.titre,
    required this.icone,
    this.lignes = const [],
  });

  final String titre;
  final IconData icone;
  final List<Widget> lignes;

  @override
  Widget build(BuildContext context) => SanadCard(
        couleur: SanadCouleurs.vert,
        child: Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: SanadCouleurs.blanc,
              foregroundColor: SanadCouleurs.noir,
              child: Icon(icone),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titre, style: Theme.of(context).textTheme.titleMedium),
                  ...lignes,
                ],
              ),
            ),
          ],
        ),
      );
}
