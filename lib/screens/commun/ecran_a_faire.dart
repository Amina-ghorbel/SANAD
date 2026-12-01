import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/sanad_button.dart';

/// ÉCRAN PROVISOIRE — à remplacer par votre propre écran.
///
/// Il sert uniquement à tester la navigation avant que les vrais écrans existent.
/// [liens] : boutons pour aller vers d'autres routes (libellé → chemin).
class EcranAFaire extends StatelessWidget {
  const EcranAFaire({super.key, required this.titre, this.liens = const {}});

  final String titre;
  final Map<String, String> liens;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(titre)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Écran « $titre » à construire.', style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 24),
          for (final lien in liens.entries) ...[
            SanadButton(
              texte: lien.key,
              icone: Icons.arrow_forward,
              onPressed: () => context.push(lien.value),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}
