import 'package:geolocator/geolocator.dart';

/// Résultat d'une demande de position : soit une position, soit la raison de l'échec.
class ResultatPosition {
  const ResultatPosition.trouvee(Position this.position) : raison = null;
  const ResultatPosition.echec(String this.raison) : position = null;

  final Position? position;
  final String? raison;

  bool get ok => position != null;
}

/// Accès au GPS, utilisé par « Déclarer un besoin » et par l'alerte d'urgence.
class LocalisationService {
  LocalisationService._();

  /// Demande la position actuelle, en [delai] maximum (5 s par défaut, séquence 2).
  ///
  /// Ne lève JAMAIS d'exception : en cas de problème (GPS éteint, permission
  /// refusée, délai dépassé), on renvoie un échec avec une raison lisible,
  /// et l'appelant continue sans position.
  static Future<ResultatPosition> positionActuelle({
    Duration delai = const Duration(seconds: 5),
  }) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const ResultatPosition.echec('La localisation du téléphone est désactivée.');
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission(); // affiche la demande Android
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return const ResultatPosition.echec('Autorisation de localisation refusée.');
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(accuracy: LocationAccuracy.high, timeLimit: delai),
      );
      return ResultatPosition.trouvee(position);
    } catch (_) {
      // Délai dépassé (ex. à l'intérieur d'un bâtiment) : on se rabat sur la
      // dernière position connue du téléphone, si elle existe.
      try {
        final derniere = await Geolocator.getLastKnownPosition();
        if (derniere != null) return ResultatPosition.trouvee(derniere);
      } catch (_) {}
      return const ResultatPosition.echec('Position indisponible pour le moment.');
    }
  }

  /// Lien Google Maps ouvrable depuis n'importe quel téléphone (même sans SANAD).
  static String lienCarte(double latitude, double longitude) =>
      'https://maps.google.com/?q=${latitude.toStringAsFixed(6)},${longitude.toStringAsFixed(6)}';
}
