// Mes missions : besoins dont intervenantId == intervenant connecté.
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../services/mission_service.dart';
import '../../theme.dart';
import 'widgets_intervenant.dart';

class MesMissionsScreen extends StatefulWidget {
  const MesMissionsScreen({super.key});
  @override
  State<MesMissionsScreen> createState() => _MesMissionsScreenState();
}

class _MesMissionsScreenState extends State<MesMissionsScreen> {
  final _service = MissionService();
  late final _flux = _service.mesMissions(); // créé une seule fois

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mes missions')),
      body: StreamBuilder<List<BesoinVue>>(
        stream: _flux,
        builder: (context, snap) {
          if (snap.hasError) return ErreurFirestore(snap.error);
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final l = snap.data!;
          if (l.isEmpty) {
            return const Center(child: Text("Vous n'avez pas encore de mission."));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: l.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, i) {
              final b = l[i];
              return Card(
                child: ListTile(
                  minVerticalPadding: 16,
                  leading: CircleAvatar(
                    backgroundColor: couleurCategorie(b.categorie),
                    child: Icon(iconeCategorie(b.categorie),
                        color: SanadCouleurs.noir),
                  ),
                  title: Text(b.categorie),
                  subtitle: Text(
                      '${kStatutLibelle[b.statut]} · ${b.description}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/missions/${b.id}'),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
