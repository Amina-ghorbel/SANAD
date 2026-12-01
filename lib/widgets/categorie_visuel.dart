import 'package:material_ui/material_ui.dart';

import '../models/besoin.dart';

/// Icône et couleur claire de chaque catégorie, réutilisées sur plusieurs écrans.
/// (Une « extension » ajoute des propriétés à l'énumération sans modifier le modèle.)
extension CategorieVisuel on Categorie {
  IconData get icone => switch (this) {
        Categorie.pharmacie => Icons.medication,
        Categorie.courses => Icons.shopping_basket,
        Categorie.transport => Icons.directions_car,
        Categorie.autre => Icons.volunteer_activism,
      };

  Color get couleurClaire => switch (this) {
        Categorie.pharmacie => const Color(0xFFFDE7D6),
        Categorie.courses => const Color(0xFFDCF3E5),
        Categorie.transport => const Color(0xFFECE8FB),
        Categorie.autre => const Color(0xFFFFF3C4),
      };
}
