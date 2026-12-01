import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/besoin.dart';
import '../../models/utilisateur.dart';
import '../../services/besoin_service.dart';
import '../../services/utilisateur_service.dart';
import '../../theme.dart';
import '../../widgets/categorie_visuel.dart';
import '../../widgets/etapes_statut.dart';
import '../../widgets/sanad_button.dart';
import '../../widgets/sanad_card.dart';

/// Suivi d'une demande en temps réel (maquette s05).
///
/// Démo pour l'oral : changez le champ « statut » du document dans la console
/// Firebase, ou acceptez la demande depuis l'interface intervenant :
/// cet écran se met à jour tout seul, sans recharger.
class SuiviScreen extends StatelessWidget {
  const SuiviScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ma demande')),
      body: StreamBuilder<Besoin>(
        stream: BesoinService().suivre(id),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('Erreur : ${snapshot.error}'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          final besoin = snapshot.data!;
          final textes = Theme.of(context).textTheme;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
            children: [
              SanadCard(child: EtapesStatut(statut: besoin.statut)),
              const SizedBox(height: 16),
              SanadCard(
                couleur: besoin.categorie.couleurClaire,
                child: Row(
                  children: [
                    Icon(besoin.categorie.icone, size: 36),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(besoin.categorie.libelle, style: textes.titleMedium),
                          Text(besoin.description),
                          Text(besoin.budget == null
                              ? 'Sans budget'
                              : 'Budget : ${besoin.budget!.toInt()} DT'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (besoin.intervenantId == null)
                SanadCard(
                  child: Row(
                    children: [
                      const Icon(Icons.hourglass_top, size: 32),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text('En attente d\'un intervenant proche…',
                            style: textes.bodyLarge),
                      ),
                    ],
                  ),
                )
              else
                _CarteIntervenant(intervenantId: besoin.intervenantId!),
              const SizedBox(height: 24),
              // Le chat n'a de sens qu'une fois un intervenant trouvé.
              if (besoin.intervenantId != null)
                SanadButton(
                  texte: 'Ouvrir le chat',
                  icone: Icons.chat,
                  couleur: SanadCouleurs.violet,
                  onPressed: () => context.push('/demandes/$id/chat'),
                ),
              if (besoin.statut == StatutBesoin.termine) ...[
                const SizedBox(height: 12),
                SanadButton(
                  texte: 'Évaluer l\'intervenant',
                  icone: Icons.star,
                  onPressed: () => context.push('/demandes/$id/evaluer'),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _CarteIntervenant extends StatelessWidget {
  const _CarteIntervenant({required this.intervenantId});

  final String intervenantId;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return StreamBuilder<Utilisateur?>(
      stream: UtilisateurService().suivre(intervenantId),
      builder: (context, snapshot) {
        final intervenant = snapshot.data;
        final nom = (intervenant == null || intervenant.nom.isEmpty)
            ? intervenantId
            : intervenant.nom;
        final verifie = intervenant?.estVerifie ?? false;
        return SanadCard(
          couleur: SanadCouleurs.vert,
          descriptionTalkBack:
              'Votre intervenant : $nom${verifie ? ', vérifié' : ''}',
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: SanadCouleurs.blanc,
                child: Text(
                  nom.isEmpty ? '?' : nom.substring(0, 1).toUpperCase(),
                  style: textes.titleMedium,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Votre intervenant', style: textes.bodySmall),
                    Text(nom, style: textes.titleMedium),
                    if (verifie)
                      Row(
                        children: [
                          const Icon(Icons.verified, size: 18),
                          const SizedBox(width: 4),
                          Text('Profil vérifié', style: textes.bodySmall),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
