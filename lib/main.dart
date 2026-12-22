import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';

// Fichier créé automatiquement par la commande « flutterfire configure ».
import 'firebase_options.dart';
import 'router.dart';
import 'services/session_courante.dart';
import 'theme.dart';

Future<void> main() async {
  // Obligatoire avant d'utiliser un plugin (Firebase) avant runApp.
  WidgetsFlutterBinding.ensureInitialized();
  // Connecte l'application au projet Firebase SANAD (Firestore, Auth…).
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // App Check : Firebase n'accepte que les requêtes de la VRAIE application
  // (exigé par l'assistant IA). En debug, un jeton de test est affiché dans la
  // console : l'enregistrer dans Firebase → App Check → Gérer les jetons de débogage.
  try {
    await FirebaseAppCheck.instance.activate(
      // Syntaxe de firebase_app_check 0.5 : un objet « fournisseur ».
      providerAndroid: kDebugMode
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
    );
  } catch (_) {
    // Sans App Check, l'application fonctionne ; seul l'assistant IA passe en mode hors ligne.
  }
  // Suit la connexion et le profil : protège les pages selon le rôle.
  SessionCourante.instance.demarrer();
  runApp(const SanadApp());
}

class SanadApp extends StatelessWidget {
  const SanadApp({super.key});

  @override
  Widget build(BuildContext context) {
    // MaterialApp.router (et non MaterialApp) : c'est go_router qui gère les pages.
    return MaterialApp.router(
      title: 'SANAD',
      debugShowCheckedModeBanner: false,
      theme: sanadTheme(),
      routerConfig: routeur,
    );
  }
}