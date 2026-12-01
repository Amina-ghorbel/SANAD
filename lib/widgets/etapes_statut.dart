import 'package:material_ui/material_ui.dart';

import '../models/besoin.dart';
import '../theme.dart';

/// Les 4 étapes d'une demande (En attente → Acceptée → En cours → Terminée).
/// Les étapes passées ou actuelle sont en vert, les suivantes en blanc.
class EtapesStatut extends StatelessWidget {
  const EtapesStatut({super.key, required this.statut});

  final StatutBesoin statut;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Statut de la demande : ${statut.libelle}',
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final etape in StatutBesoin.values)
            Expanded(
              child: Column(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: etape.index <= statut.index ? SanadCouleurs.vert : SanadCouleurs.blanc,
                      border: Border.all(color: SanadCouleurs.noir, width: 2),
                    ),
                    child: etape.index <= statut.index ? const Icon(Icons.check, size: 20) : null,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    etape.libelle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: etape == statut ? FontWeight.w800 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
