import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/session_courante.dart';
import '../../models/besoin.dart';
import '../../services/besoin_service.dart';
import '../../widgets/categorie_visuel.dart';
import '../../widgets/sanad_card.dart';
import '../../widgets/etat_erreur.dart';

/// Onglet « Demandes » : la liste des demandes de la personne, mise à jour en direct.
class MesDemandesScreen extends StatelessWidget {
  const MesDemandesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mes demandes')),
      // StreamBuilder écoute le Stream et redessine l'écran à chaque nouvelle valeur.
      body: StreamBuilder<List<Besoin>>(
        stream: BesoinService().mesDemandes(SessionCourante.instance.uidObligatoire),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return EtatErreur(snapshot.error);
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator()); // chargement
          }
          final demandes = snapshot.data!;
          if (demandes.isEmpty) {
            return const Center(child: Text('Aucune demande pour l\'instant.'));
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
            itemCount: demandes.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, i) => _CarteDemande(demandes[i]),
          );
        },
      ),
    );
  }
}

class _CarteDemande extends StatelessWidget {
  const _CarteDemande(this.besoin);

  final Besoin besoin;

  @override
  Widget build(BuildContext context) {
    return SanadCard(
      onTap: () => context.push('/demandes/${besoin.id}'),
      descriptionTalkBack:
          '${besoin.categorie.libelle} : ${besoin.description}. Statut : ${besoin.statut.libelle}',
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: besoin.categorie.couleurClaire,
            child: Icon(besoin.categorie.icone),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(besoin.categorie.libelle, style: Theme.of(context).textTheme.titleMedium),
                Text(besoin.description, maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          Chip(label: Text(besoin.statut.libelle)),
        ],
      ),
    );
  }
}
