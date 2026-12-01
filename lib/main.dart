import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

// Fichier créé automatiquement par la commande « flutterfire configure ».
import 'firebase_options.dart';
import 'router.dart';
import 'theme.dart';

Future<void> main() async {
  // Obligatoire avant d'utiliser un plugin (Firebase) avant runApp.
  WidgetsFlutterBinding.ensureInitialized();
  // Connecte l'application au projet Firebase SANAD (Firestore, Auth…).
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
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
