import 'package:material_ui/material_ui.dart';

import '../../models/besoin.dart';
import '../../services/besoin_service.dart';
import '../../theme.dart';
import '../../widgets/categorie_visuel.dart';
import '../../widgets/etapes_statut.dart';
import '../../widgets/sanad_button.dart';
import '../../widgets/sanad_card.dart';

/// Mission de l'intervenant (maquette s09) : il fait avancer le statut.
/// Chaque appui met à jour Firestore, et l'écran de suivi de la personne aidée
/// change en direct.
class MissionScreen extends StatelessWidget {
  const MissionScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    final service = BesoinService();
    return Scaffold(
      appBar: AppBar(title: const Text('Mission')),
      body: StreamBuilder<Besoin>(
        stream: service.suivre(id),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('Erreur : ${snapshot.error}'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          final b = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SanadCard(child: EtapesStatut(statut: b.statut)),
              const SizedBox(height: 16),
              SanadCard(
                couleur: b.categorie.couleurClaire,
                child: Row(children: [
                  Icon(b.categorie.icone, size: 36),
                  const SizedBox(width: 12),
                  Expanded(child: Text('${b.categorie.libelle} · ${b.description}')),
                ]),
              ),
              const SizedBox(height: 24),
              if (b.statut == StatutBesoin.accepte)
                SanadButton(
                  texte: 'Je suis en route / achat en cours',
                  icone: Icons.directions_walk,
                  onPressed: () => service.changerStatut(id, StatutBesoin.enCours),
                ),
              if (b.statut == StatutBesoin.enCours)
                SanadButton(
                  texte: 'Mission terminée',
                  icone: Icons.task_alt,
                  couleur: SanadCouleurs.vert,
                  onPressed: () => service.changerStatut(id, StatutBesoin.termine),
                ),
              if (b.statut == StatutBesoin.termine)
                const Center(child: Text('Merci pour votre aide !')),
            ],
          );
        },
      ),
    );
  }
}
