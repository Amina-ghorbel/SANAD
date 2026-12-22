import 'dart:async';
import 'dart:math' as math;

import 'package:sensors_plus/sensors_plus.dart';

/// Algorithme de détection de chute, SANS dépendance au téléphone (testable).
///
/// Une chute se reconnaît en 3 temps, sur l'accéléromètre (gravité comprise) :
///  1. chute libre : l'accélération totale tombe près de 0 (< 3 m/s²) ;
///  2. choc : moins d'une seconde après, un pic violent (> 25 m/s²) ;
///  3. immobilité : ensuite, le téléphone reste immobile (~9,81 m/s²)
///     pendant 2 secondes. Si la personne se relève et bouge, pas d'alerte.
class AnalyseurChute {
  AnalyseurChute({
    this.seuilChuteLibre = 3.0,
    this.seuilChoc = 25.0,
    this.fenetreChoc = const Duration(milliseconds: 1000),
    this.attenteMaxApresChoc = const Duration(seconds: 6),
    this.dureeImmobile = const Duration(seconds: 2),
    this.toleranceImmobile = 2.0,
  });

  final double seuilChuteLibre;
  final double seuilChoc;
  final Duration fenetreChoc;
  final Duration attenteMaxApresChoc;
  final Duration dureeImmobile;
  final double toleranceImmobile;

  static const _gravite = 9.81;

  DateTime? _debutChuteLibre;
  DateTime? _choc;
  DateTime? _debutImmobile;

  /// Ajoute une mesure (m/s²). Renvoie true au moment où la chute est confirmée.
  bool ajouter(double x, double y, double z, DateTime t) {
    final norme = math.sqrt(x * x + y * y + z * z);

    // Avant le choc : on cherche « chute libre puis choc ».
    final choc = _choc;
    if (choc == null) {
      if (norme < seuilChuteLibre) {
        _debutChuteLibre ??= t;
        return false;
      }
      final debut = _debutChuteLibre;
      if (debut == null) return false;
      if (t.difference(debut) > fenetreChoc) {
        _debutChuteLibre = null; // trop tard : ce n'était pas une chute
      } else if (norme > seuilChoc) {
        _choc = t;
      }
      return false;
    }

    // Après le choc : la personne reste-t-elle immobile ?
    if (t.difference(choc) > attenteMaxApresChoc) {
      reinitialiser(); // elle a bougé : pas d'alerte
      return false;
    }
    if ((norme - _gravite).abs() < toleranceImmobile) {
      final immobile = _debutImmobile ??= t;
      if (t.difference(immobile) >= dureeImmobile) {
        reinitialiser();
        return true;
      }
    } else {
      _debutImmobile = null;
    }
    return false;
  }

  void reinitialiser() {
    _debutChuteLibre = null;
    _choc = null;
    _debutImmobile = null;
  }
}

/// Écoute l'accéléromètre et prévient quand une chute est détectée.
///
/// Limite assumée : la surveillance fonctionne quand SANAD est ouverte
/// (au premier plan). Une surveillance permanente demanderait un service
/// Android en arrière-plan, plus gourmand en batterie.
class DetectionChute {
  StreamSubscription<AccelerometerEvent>? _abonnement;
  final _analyseur = AnalyseurChute();

  bool get active => _abonnement != null;

  void demarrer(void Function() surChute) {
    if (active) return;
    _abonnement = accelerometerEventStream(samplingPeriod: SensorInterval.gameInterval)
        .listen(
      (e) {
        if (_analyseur.ajouter(e.x, e.y, e.z, DateTime.now())) surChute();
      },
      onError: (Object _) => arreter(), // pas d'accéléromètre : on s'arrête
      cancelOnError: true,
    );
  }

  void arreter() {
    _abonnement?.cancel();
    _abonnement = null;
    _analyseur.reinitialiser();
  }
}
