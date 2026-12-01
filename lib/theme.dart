import 'package:material_ui/material_ui.dart';

/// Couleurs de la charte graphique SANAD.
/// On les regroupe ici pour ne jamais écrire un code couleur en dur dans un écran.
class SanadCouleurs {
  SanadCouleurs._(); // empêche de créer une instance : on utilise SanadCouleurs.orange, etc.

  static const orange = Color(0xFFF6A04D); // personne aidée
  static const corail = Color(0xFFE8735A); // intervenant + urgence
  static const vert = Color(0xFF5FC38A); // santé, validation
  static const violet = Color(0xFF9D8CE8); // voix, chat
  static const jaune = Color(0xFFF4D35E); // action principale
  static const noir = Color(0xFF151515); // textes, contours
  static const blanc = Colors.white;
  static const fond = Color(0xFFFFF8F0); // fond très clair, légèrement chaud
}

/// Mesures communes de la charte (contour 2 px, coins 16 px, zone tactile 48 dp).
class SanadMesures {
  SanadMesures._();

  static const double contour = 2;
  static const double rayon = 16;
  static const double zoneTactileMin = 48;
  static const double hauteurBouton = 56;

  static final bordure = BorderRadius.circular(rayon);
  static const cote = BorderSide(color: SanadCouleurs.noir, width: contour);
}

/// Thème global de l'application, utilisé dans main.dart.
ThemeData sanadTheme() {
  // Texte toujours noir sur les couleurs : le contraste est > 4,5:1 (WCAG AA)
  // pour toutes les couleurs de la charte. Le texte blanc sur corail, lui, échouerait.
  const schema = ColorScheme.light(
    primary: SanadCouleurs.jaune,
    onPrimary: SanadCouleurs.noir,
    secondary: SanadCouleurs.violet,
    onSecondary: SanadCouleurs.noir,
    tertiary: SanadCouleurs.vert,
    onTertiary: SanadCouleurs.noir,
    error: SanadCouleurs.corail,
    onError: SanadCouleurs.noir,
    surface: SanadCouleurs.blanc,
    onSurface: SanadCouleurs.noir,
    outline: SanadCouleurs.noir,
  );

  // Tailles de texte : 16 sp minimum partout. Flutter applique ensuite
  // automatiquement le réglage « taille du texte » du téléphone (texte agrandissable).
  const textes = TextTheme(
    headlineMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
    titleLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
    titleMedium: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
    bodyLarge: TextStyle(fontSize: 18),
    bodyMedium: TextStyle(fontSize: 16),
    bodySmall: TextStyle(fontSize: 16),
    labelLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    labelMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
  );

  final formeArrondie = RoundedRectangleBorder(
    borderRadius: SanadMesures.bordure,
    side: SanadMesures.cote,
  );

  return ThemeData(
    useMaterial3: true,
    // Police Inter (déclarée dans pubspec.yaml), comme sur les maquettes.
    fontFamily: 'Inter',
    colorScheme: schema,
    scaffoldBackgroundColor: SanadCouleurs.fond,
    textTheme: textes.apply(
      bodyColor: SanadCouleurs.noir,
      displayColor: SanadCouleurs.noir,
    ),
    // Garantit des zones tactiles d'au moins 48 dp.
    materialTapTargetSize: MaterialTapTargetSize.padded,

    appBarTheme: const AppBarTheme(
      backgroundColor: SanadCouleurs.fond,
      foregroundColor: SanadCouleurs.noir,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w800,
        color: SanadCouleurs.noir,
      ),
    ),

    // Cartes blanches, contour noir 2 px, coins 16 px.
    cardTheme: CardThemeData(
      color: SanadCouleurs.blanc,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: formeArrondie,
    ),

    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: SanadCouleurs.jaune,
        foregroundColor: SanadCouleurs.noir,
        minimumSize: const Size(SanadMesures.zoneTactileMin, SanadMesures.hauteurBouton),
        shape: formeArrondie,
        textStyle: textes.labelLarge,
      ),
    ),

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: SanadCouleurs.noir,
        minimumSize: const Size(SanadMesures.zoneTactileMin, SanadMesures.hauteurBouton),
        shape: formeArrondie,
        side: SanadMesures.cote,
        textStyle: textes.labelLarge,
      ),
    ),

    // Champs de saisie : même style que les cartes.
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: SanadCouleurs.blanc,
      labelStyle: const TextStyle(fontSize: 16, color: SanadCouleurs.noir),
      border: OutlineInputBorder(
        borderRadius: SanadMesures.bordure,
        borderSide: SanadMesures.cote,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: SanadMesures.bordure,
        borderSide: SanadMesures.cote,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: SanadMesures.bordure,
        borderSide: const BorderSide(color: SanadCouleurs.noir, width: 3),
      ),
    ),

    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: SanadCouleurs.blanc,
      height: 72,
      // Les libellés restent toujours visibles : icône + texte (accessibilité).
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      labelTextStyle: WidgetStatePropertyAll(textes.labelMedium),
      iconTheme: const WidgetStatePropertyAll(
        IconThemeData(color: SanadCouleurs.noir, size: 28),
      ),
    ),

    tabBarTheme: const TabBarThemeData(
      labelColor: SanadCouleurs.noir,
      unselectedLabelColor: SanadCouleurs.noir,
      indicatorColor: SanadCouleurs.noir,
      labelStyle: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      unselectedLabelStyle: TextStyle(fontSize: 16),
    ),
  );
}
