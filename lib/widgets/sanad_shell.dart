import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'urgence_button.dart';

/// Un onglet de la barre du bas : icône + libellé (toujours affichés ensemble).
class Onglet {
  const Onglet(this.libelle, this.icone, this.iconeActive);
  final String libelle;
  final IconData icone;
  final IconData iconeActive;
}

/// Squelette commun aux 3 profils : la page de l'onglet courant + la barre du bas.
///
/// go_router fournit [navigationShell] : il garde en mémoire la pile de pages de
/// chaque onglet (StatefulShellRoute), donc changer d'onglet ne perd pas la position.
class SanadShell extends StatelessWidget {
  const SanadShell({
    super.key,
    required this.navigationShell,
    required this.onglets,
    required this.couleurProfil,
    this.afficherUrgence = false,
  });

  final StatefulNavigationShell navigationShell;
  final List<Onglet> onglets;
  final Color couleurProfil;

  /// true uniquement pour la personne aidée : le bouton URGENCE reste visible.
  final bool afficherUrgence;

  void _changerOnglet(int index) {
    // Si on appuie sur l'onglet déjà actif, on revient à sa première page.
    navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      floatingActionButton: afficherUrgence
          ? UrgenceButton(
              // Ouvre l'écran d'alerte en plein écran, par-dessus l'onglet courant.
              onPressed: () => context.push('/urgence'),
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: SanadMesures.cote),
        ),
        child: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: _changerOnglet,
          indicatorColor: couleurProfil,
          destinations: [
            for (final o in onglets)
              NavigationDestination(
                icon: Icon(o.icone),
                selectedIcon: Icon(o.iconeActive),
                label: o.libelle,
              ),
          ],
        ),
      ),
    );
  }
}
