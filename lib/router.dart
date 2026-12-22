import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'models/besoin.dart';
import 'screens/beneficiaire/accueil_screen.dart';
import 'screens/beneficiaire/chat_screen.dart';
import 'screens/beneficiaire/declarer_screen.dart';
import 'screens/beneficiaire/evaluer_screen.dart';
import 'screens/beneficiaire/mes_demandes_screen.dart';
import 'screens/beneficiaire/profil_screen.dart';
import 'screens/beneficiaire/sante_screen.dart';
import 'screens/beneficiaire/suivi_screen.dart';
import 'screens/beneficiaire/urgence_screen.dart';
import 'screens/commun/code_screen.dart';
import 'screens/commun/connexion_screen.dart';
import 'screens/intervenant/besoins_proches_screen.dart';
import 'screens/intervenant/mes_missions_screen.dart';
import 'screens/intervenant/mission_screen.dart';
import 'screens/intervenant/profil_intervenant_screen.dart';
import 'screens/professionnel/dossier_patient_screen.dart';
import 'screens/professionnel/mes_patients_screen.dart';
import 'screens/professionnel/profil_professionnel_screen.dart';
import 'services/session_courante.dart';
import 'theme.dart';
import 'widgets/sanad_shell.dart';
import 'widgets/surveillance_chute.dart';

// ---------------------------------------------------------------------------
// Toutes les routes de SANAD.
//
// Les pages sont PROTÉGÉES : `redirect` renvoie vers la connexion une personne
// non connectée, et chaque rôle ne voit que ses propres pages
// (voir SessionCourante.redirection).
// ---------------------------------------------------------------------------

/// Clé du navigateur principal : les routes qui l'utilisent s'affichent
/// en plein écran, PAR-DESSUS la barre du bas.
final _cleRacine = GlobalKey<NavigatorState>();

final routeur = GoRouter(
  navigatorKey: _cleRacine,
  initialLocation: '/connexion',
  // Le routeur réévalue la redirection à chaque connexion / déconnexion /
  // changement de profil.
  refreshListenable: SessionCourante.instance,
  redirect: (context, state) {
    final session = SessionCourante.instance;
    return SessionCourante.redirection(
      pret: session.pret,
      connecte: session.connecte,
      role: session.profil?.role,
      adresse: state.matchedLocation,
    );
  },
  routes: [
    // ---------------- Commun : connexion ----------------
    GoRoute(
      path: '/connexion',
      builder: (context, state) => const ConnexionScreen(),
    ),
    GoRoute(
      path: '/code',
      // extra : le numéro saisi sur l'écran de connexion.
      builder: (context, state) => CodeScreen(telephone: state.extra as String?),
    ),

    // Alerte d'urgence : plein écran, accessible depuis tous les onglets.
    GoRoute(
      path: '/urgence',
      parentNavigatorKey: _cleRacine,
      // ?chute=1 : ouvert automatiquement après une chute détectée.
      builder: (context, state) => UrgenceScreen(
        apresChute: state.uri.queryParameters['chute'] == '1',
      ),
    ),

    // ---------------- Personne aidée : 4 onglets ----------------
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) => SurveillanceChute(
        // Désactivable par la personne dans son profil.
        active: SessionCourante.instance.profil?.detectionChute ?? true,
        child: SanadShell(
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
                          .asNameMap()[state.uri.queryParameters['categorie']] ??
                      Categorie.autre,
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
                    builder: (context, state) =>
                        ChatScreen(besoinId: state.pathParameters['id']!),
                  ),
                  GoRoute(
                    path: 'evaluer',
                    builder: (context, state) =>
                        EvaluerScreen(besoinId: state.pathParameters['id']!),
                  ),
                ],
              ),
            ],
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/sante',
            builder: (context, state) => const SanteScreen(),
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/profil',
            builder: (context, state) => const ProfilScreen(),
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
                routes: [
                  GoRoute(
                    path: 'chat', // le même chat que la personne aidée
                    builder: (context, state) =>
                        ChatScreen(besoinId: state.pathParameters['id']!),
                  ),
                ],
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
                routes: [
                  GoRoute(
                    path: 'chat',
                    builder: (context, state) =>
                        ChatScreen(besoinId: state.pathParameters['id']!),
                  ),
                ],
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
            builder: (context, state) => const MesPatientsScreen(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (context, state) =>
                    DossierPatientScreen(patientId: state.pathParameters['id']!),
              ),
            ],
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/pro/profil',
            builder: (context, state) => const ProfilProfessionnelScreen(),
          ),
        ]),
      ],
    ),
  ],
);
