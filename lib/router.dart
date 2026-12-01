import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'models/besoin.dart';
import 'screens/beneficiaire/accueil_screen.dart';
import 'screens/beneficiaire/declarer_screen.dart';
import 'screens/beneficiaire/mes_demandes_screen.dart';
import 'screens/beneficiaire/suivi_screen.dart';
import 'screens/beneficiaire/urgence_screen.dart';
import 'screens/commun/ecran_a_faire.dart';
import 'screens/intervenant/besoins_proches_screen.dart';
import 'screens/intervenant/mes_missions_screen.dart';
import 'screens/intervenant/mission_screen.dart';
import 'screens/intervenant/profil_intervenant_screen.dart';
import 'theme.dart';
import 'widgets/sanad_shell.dart';

// ---------------------------------------------------------------------------
// Toutes les routes de SANAD.
//
// Pour l'instant chaque route affiche EcranAFaire (écran provisoire).
// Quand vous écrivez un vrai écran, remplacez simplement EcranAFaire(...) par
// votre widget, par exemple : builder: (context, state) => const AccueilScreen().
// ---------------------------------------------------------------------------

/// Clé du navigateur principal : les routes qui l'utilisent s'affichent
/// en plein écran, PAR-DESSUS la barre du bas.
final _cleRacine = GlobalKey<NavigatorState>();

final routeur = GoRouter(
  navigatorKey: _cleRacine,
  initialLocation: '/connexion',
  routes: [
    // ---------------- Commun : connexion ----------------
    GoRoute(
      path: '/connexion',
      builder: (context, state) => const EcranAFaire(
        titre: 'Connexion par SMS',
        liens: {'Recevoir le code': '/code'},
      ),
    ),
    GoRoute(
      path: '/code',
      builder: (context, state) => const EcranAFaire(
        titre: 'Code et choix du profil',
        // Provisoire : permet de tester les 3 interfaces sans Firebase.
        liens: {
          'Je suis une personne aidée': '/accueil',
          'Je suis intervenant': '/besoins',
          'Je suis professionnel de santé': '/patients',
        },
      ),
    ),

    // Alerte d'urgence : plein écran, accessible depuis tous les onglets.
    GoRoute(
      path: '/urgence',
      parentNavigatorKey: _cleRacine,
      builder: (context, state) => const UrgenceScreen(),
    ),

    // ---------------- Personne aidée : 4 onglets ----------------
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) => SanadShell(
        navigationShell: navigationShell,
        couleurProfil: SanadCouleurs.orange,
        afficherUrgence: true,
        onglets: const [
          Onglet('Accueil', Icons.home_outlined, Icons.home),
          Onglet('Demandes', Icons.list_alt_outlined, Icons.list_alt),
          Onglet('Santé', Icons.favorite_outline, Icons.favorite),
          Onglet('Profil', Icons.person_outline, Icons.person),
        ],
      ),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/accueil',
            builder: (context, state) => const AccueilScreen(),
            routes: [
              GoRoute(
                path: 'declarer', // → /accueil/declarer
                // La catégorie arrive dans l'adresse : ?categorie=pharmacie
                // ?categorie=pharmacie&voix=1 : la catégorie choisie, et voix=1 pour
                // lancer la dictée tout de suite (raccourci « Dicter » de l'accueil).
                builder: (context, state) => DeclarerScreen(
                  categorie: Categorie.values
                      .byName(state.uri.queryParameters['categorie'] ?? 'autre'),
                  demarrerDictee: state.uri.queryParameters['voix'] == '1',
                ),
              ),
            ],
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/demandes',
            builder: (context, state) => const MesDemandesScreen(),
            routes: [
              GoRoute(
                path: ':id', // → /demandes/d1 ; l'id se lit avec state.pathParameters['id']
                builder: (context, state) =>
                    SuiviScreen(id: state.pathParameters['id']!),
                routes: [
                  GoRoute(
                    path: 'chat',
                    builder: (context, state) => EcranAFaire(
                        titre: 'Chat – demande ${state.pathParameters['id']}'),
                  ),
                  GoRoute(
                    path: 'evaluer',
                    builder: (context, state) =>
                        const EcranAFaire(titre: 'Évaluer l\'intervenant'),
                  ),
                ],
              ),
            ],
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/sante',
            builder: (context, state) => const EcranAFaire(
                titre: 'Santé (Traitements / Rendez-vous / Médecins)'),
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/profil',
            builder: (context, state) => const EcranAFaire(titre: 'Mon profil'),
          ),
        ]),
      ],
    ),

    // ---------------- Intervenant : 3 onglets ----------------
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) => SanadShell(
        navigationShell: navigationShell,
        couleurProfil: SanadCouleurs.corail,
        onglets: const [
          Onglet('Besoins', Icons.map_outlined, Icons.map),
          Onglet('Missions', Icons.assignment_outlined, Icons.assignment),
          Onglet('Profil', Icons.person_outline, Icons.person),
        ],
      ),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/besoins',
            builder: (context, state) => const BesoinsProchesScreen(),
            routes: [
              GoRoute(
                path: ':id',
                // Fiche d'une demande : accepter (transaction) puis suivre la mission.
                builder: (context, state) =>
                    MissionScreen(id: state.pathParameters['id']!),
              ),
            ],
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/missions',
            builder: (context, state) => const MesMissionsScreen(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (context, state) =>
                    MissionScreen(id: state.pathParameters['id']!),
              ),
            ],
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/intervenant/profil',
            builder: (context, state) => const ProfilIntervenantScreen(),
          ),
        ]),
      ],
    ),

    // ---------------- Professionnel de santé : 2 onglets ----------------
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) => SanadShell(
        navigationShell: navigationShell,
        couleurProfil: SanadCouleurs.vert,
        onglets: const [
          Onglet('Patients', Icons.groups_outlined, Icons.groups),
          Onglet('Profil', Icons.person_outline, Icons.person),
        ],
      ),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/patients',
            builder: (context, state) => const EcranAFaire(
              titre: 'Mes patients',
              liens: {'Voir le patient p1 (exemple)': '/patients/p1'},
            ),
            routes: [
              GoRoute(
                path: ':id',
                builder: (context, state) => EcranAFaire(
                    titre: 'Dossier du patient ${state.pathParameters['id']}'),
              ),
            ],
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/pro/profil',
            builder: (context, state) =>
                const EcranAFaire(titre: 'Profil professionnel'),
          ),
        ]),
      ],
    ),
  ],
);
