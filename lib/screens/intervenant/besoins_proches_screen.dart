import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../demo.dart';
import '../../models/besoin.dart';
import '../../services/besoin_service.dart';
import '../../theme.dart';
import '../../widgets/categorie_visuel.dart';
import '../../widgets/sanad_button.dart';
import '../../widgets/sanad_card.dart';

/// Onglet « Besoins » de l'intervenant (maquette s08) : les demandes en attente,
/// en temps réel. Une demande acceptée par quelqu'un disparaît aussitôt de la liste.
class BesoinsProchesScreen extends StatelessWidget {
  const BesoinsProchesScreen({super.key});

  Future<void> _accepter(BuildContext context, Besoin besoin) async {
    final ok = await BesoinService().accepter(besoin.id!, idIntervenantDemo);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok
          ? 'Demande acceptée. Bonne mission !'
          : 'Trop tard : un autre intervenant a déjà accepté cette demande.'),
    ));
    if (ok) context.go('/missions/${besoin.id}');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Besoins près de vous')),
      body: StreamBuilder<List<Besoin>>(
        stream: BesoinService().besoinsEnAttente(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('Erreur : ${snapshot.error}'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          final besoins = snapshot.data!;
          if (besoins.isEmpty) {
            return const Center(child: Text('Aucune demande en attente pour le moment.'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: besoins.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              final b = besoins[i];
              return SanadCard(
                couleur: b.categorie.couleurClaire,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(b.categorie.icone, size: 32),
                        const SizedBox(width: 10),
                        Text(b.categorie.libelle, style: Theme.of(context).textTheme.titleMedium),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(b.description),
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, children: [
                      Chip(label: Text(b.estBenevole ? 'Bénévole' : 'Payé')),
                      if (b.budget != null) Chip(label: Text('Budget ${b.budget!.toInt()} DT')),
                    ]),
                    const SizedBox(height: 8),
                    SanadButton(
                      texte: 'Accepter',
                      icone: Icons.check_circle,
                      couleur: SanadCouleurs.vert,
                      onPressed: () => _accepter(context, b),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
