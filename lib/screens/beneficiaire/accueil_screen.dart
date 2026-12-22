import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/session_courante.dart';
import '../../models/besoin.dart';
import '../../services/besoin_service.dart';
import '../../theme.dart';
import '../../widgets/apparition.dart';
import '../../widgets/carte_ombree.dart';
import '../../widgets/categorie_visuel.dart';

/// Accueil de la personne aidée (maquette s03).
///
/// Objectif « 3 appuis » : ici se fait l'appui 1 (choisir une catégorie
/// ou dicter directement). La demande en cours est suivie en temps réel.
class AccueilScreen extends StatelessWidget {
  const AccueilScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          // 120 px en bas : place pour le bouton URGENCE (SanadShell).
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
          children: [
            Apparition(child: _EnTete(prenom: SessionCourante.instance.prenom)),
            const SizedBox(height: 22),
            Semantics(
              header: true,
              child: Text('De quoi avez-vous besoin ?', style: textes.titleLarge),
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true, // la grille prend juste la place de ses tuiles
              physics: const NeverScrollableScrollPhysics(), // c'est la ListView qui défile
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 1.05,
              // Les tuiles arrivent l'une après l'autre (effet cascade).
              children: [
                for (final (i, c) in Categorie.values.indexed)
                  Apparition(
                    delai: Duration(milliseconds: 120 + 80 * i),
                    child: _Tuile(categorie: c),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Apparition(
              delai: const Duration(milliseconds: 480),
              child: CarteOmbree(
              couleur: SanadCouleurs.violet,
              descriptionTalkBack: 'Dicter ma demande à la voix',
              // ?voix=1 : l'écran Déclarer lance l'écoute tout de suite.
              onTap: () => context.push('/accueil/declarer?categorie=autre&voix=1'),
              child: const Row(
                children: [
                  _Pastille(icone: Icons.mic),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Dicter ma demande',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                        Text('Parlez, SANAD écrit pour vous'),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, size: 30),
                ],
              ),
            ),
            ),
            const SizedBox(height: 18),
            const Apparition(delai: Duration(milliseconds: 560), child: _DemandeEnCours()),
          ],
        ),
      ),
    );
  }
}

/// Bandeau d'accueil : avatar, salutation et date du jour.
class _EnTete extends StatelessWidget {
  const _EnTete({required this.prenom});

  final String prenom;

  static const _jours = ['lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche'];
  static const _mois = [
    'janvier', 'février', 'mars', 'avril', 'mai', 'juin',
    'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre',
  ];

  String _dateDuJour() {
    final d = DateTime.now();
    final texte = '${_jours[d.weekday - 1]} ${d.day} ${_mois[d.month - 1]}';
    return texte[0].toUpperCase() + texte.substring(1);
  }

  String _salutation() => DateTime.now().hour < 18 ? 'Bonjour' : 'Bonsoir';

  @override
  Widget build(BuildContext context) {
    return CarteOmbree(
      degrade: const LinearGradient(
        colors: [SanadCouleurs.orange, Color(0xFFF9C38C)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      rayon: 26,
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: SanadCouleurs.noir, width: 2),
            ),
            child: CircleAvatar(
              radius: 30,
              backgroundColor: SanadCouleurs.blanc,
              child: Text(
                prenom.isEmpty ? '🙂' : prenom.substring(0, 1).toUpperCase(),
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: SanadCouleurs.noir),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(prenom.isEmpty ? _salutation() : '${_salutation()} $prenom',
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                Text(_dateDuJour(), style: const TextStyle(fontSize: 16)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Une grosse tuile de catégorie (appui 1 sur 3).
class _Tuile extends StatelessWidget {
  const _Tuile({required this.categorie});

  final Categorie categorie;

  static const _sousTitres = {
    Categorie.pharmacie: 'Médicaments',
    Categorie.courses: 'Épicerie, marché',
    Categorie.transport: 'Un trajet',
    Categorie.autre: 'Un service',
  };

  @override
  Widget build(BuildContext context) {
    return CarteOmbree(
      couleur: categorie.couleurClaire,
      rayon: 22,
      padding: const EdgeInsets.all(14),
      descriptionTalkBack: 'Demander de l\'aide : ${categorie.libelle}',
      onTap: () => context.push('/accueil/declarer?categorie=${categorie.name}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _Pastille(icone: categorie.icone, carree: true),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(categorie.libelle,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              Text(_sousTitres[categorie]!, style: const TextStyle(fontSize: 14)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Icône dans un rond (ou un carré arrondi) blanc à contour noir.
class _Pastille extends StatelessWidget {
  const _Pastille({required this.icone, this.carree = false});

  final IconData icone;
  final bool carree;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: SanadCouleurs.blanc,
        shape: carree ? BoxShape.rectangle : BoxShape.circle,
        borderRadius: carree ? BorderRadius.circular(14) : null,
        border: Border.all(color: SanadCouleurs.noir, width: 2),
      ),
      child: Icon(icone, size: 28),
    );
  }
}

/// La dernière demande non terminée, mise à jour en temps réel (StreamBuilder).
class _DemandeEnCours extends StatelessWidget {
  const _DemandeEnCours();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Besoin>>(
      stream: BesoinService().mesDemandes(SessionCourante.instance.uidObligatoire),
      builder: (context, snapshot) {
        final enCours = (snapshot.data ?? const <Besoin>[])
            .where((b) => b.statut.estActive)
            .toList();
        if (enCours.isEmpty) return const SizedBox.shrink(); // rien à afficher

        final b = enCours.first; // la plus récente (liste déjà triée)
        final avancement =
            (StatutBesoin.parcours.indexOf(b.statut) + 1) / StatutBesoin.parcours.length;
        return CarteOmbree(
          descriptionTalkBack: 'Demande en cours : ${b.categorie.libelle}, ${b.statut.libelle}',
          onTap: () => context.go('/demandes/${b.id}'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(b.categorie.icone, size: 26),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('${b.categorie.libelle} · ${b.statut.libelle}',
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: avancement,
                  minHeight: 10,
                  backgroundColor: const Color(0xFFEEEEEE),
                  color: SanadCouleurs.orange,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                b.intervenantId == null ? 'Recherche d\'un intervenant proche…' : 'Un intervenant s\'en occupe',
                style: const TextStyle(fontSize: 15),
              ),
            ],
          ),
        );
      },
    );
  }
}
