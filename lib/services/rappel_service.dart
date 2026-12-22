import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/traitement.dart';

/// Une prise prévue : quel traitement, et à quel moment.
class RappelPrevu {
  const RappelPrevu(this.traitement, this.quand);

  final Traitement traitement;
  final DateTime quand;
}

/// Lit « 14:30 » -> (14, 30). null si le texte n'est pas une heure valide.
(int, int)? lireHeure(String texte) {
  final morceaux = texte.split(':');
  if (morceaux.length != 2) return null;
  final h = int.tryParse(morceaux[0]);
  final m = int.tryParse(morceaux[1]);
  if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) return null;
  return (h, m);
}

/// Les prochaines prises (aujourd'hui et demain par défaut), de la plus
/// proche à la plus lointaine. Fonction pure : facile à tester sans téléphone.
List<RappelPrevu> rappelsAVenir(
  List<Traitement> traitements,
  DateTime maintenant, {
  int jours = 2,
}) {
  final resultat = <RappelPrevu>[];
  for (final t in traitements) {
    final debut = DateTime(t.dateDebut.year, t.dateDebut.month, t.dateDebut.day);
    final fin = t.dateFin == null
        ? null
        : DateTime(t.dateFin!.year, t.dateFin!.month, t.dateFin!.day, 23, 59, 59);
    for (final texte in t.heuresRappel) {
      final heure = lireHeure(texte);
      if (heure == null) continue;
      for (var jour = 0; jour < jours; jour++) {
        final quand = DateTime(maintenant.year, maintenant.month,
            maintenant.day + jour, heure.$1, heure.$2);
        if (!quand.isAfter(maintenant)) continue;
        if (quand.isBefore(debut)) continue;
        if (fin != null && quand.isAfter(fin)) continue;
        resultat.add(RappelPrevu(t, quand));
      }
    }
  }
  resultat.sort((a, b) => a.quand.compareTo(b.quand));
  return resultat;
}

/// Rappels de prise de médicaments : une notification QUOTIDIENNE par heure
/// de chaque traitement (flutter_local_notifications).
///
/// Principe simple et fiable : à chaque changement de la liste des traitements,
/// on annule tout puis on reprogramme tout. Les erreurs sont avalées : un
/// problème de notification ne doit jamais faire planter l'application.
class RappelService {
  RappelService();

  static bool _pret = false;

  FlutterLocalNotificationsPlugin get _plugin => FlutterLocalNotificationsPlugin();

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'prise_traitement',
      'Rappels de prise',
      channelDescription: 'Rappels pour prendre vos médicaments à l\'heure',
      importance: Importance.high,
      priority: Priority.high,
      // Confidentialité : sur l'écran verrouillé, le nom du médicament est
      // masqué (donnée de santé).
      visibility: NotificationVisibility.private,
    ),
  );

  Future<void> _initialiser() async {
    if (_pret) return;
    tz_data.initializeTimeZones();
    // SANAD est conçue pour la Tunisie : fuseau fixe, pas de dépendance en plus.
    tz.setLocalLocation(tz.getLocation('Africa/Tunis'));
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(const InitializationSettings(android: android));
    _pret = true;
  }

  /// Android 13+ : la permission POST_NOTIFICATIONS se demande à l'exécution.
  Future<void> _demanderPermission() async {
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  /// Un identifiant numérique par couple (traitement, numéro d'heure).
  int _identifiant(String traitementId, int index) =>
      (traitementId.hashCode.abs() % 200000000) * 10 + index;

  /// Prochaine date où l'heure [h]:[m] arrive (aujourd'hui si elle n'est pas
  /// passée, sinon demain) ; jamais avant le début du traitement.
  tz.TZDateTime _prochaineOccurrence(int h, int m, DateTime dateDebut) {
    final maintenant = tz.TZDateTime.now(tz.local);
    var date = tz.TZDateTime(tz.local, maintenant.year, maintenant.month, maintenant.day, h, m);
    if (!date.isAfter(maintenant)) date = date.add(const Duration(days: 1));
    final debut = tz.TZDateTime(tz.local, dateDebut.year, dateDebut.month, dateDebut.day, h, m);
    return debut.isAfter(date) ? debut : date;
  }

  Future<void> synchroniser(List<Traitement> traitements) async {
    try {
      await _initialiser();
      await _plugin.cancelAll();
      final maintenant = DateTime.now();
      var permissionDemandee = false;
      for (final t in traitements) {
        if (t.id == null) continue;
        if (t.dateFin != null) {
          final fin = DateTime(t.dateFin!.year, t.dateFin!.month, t.dateFin!.day, 23, 59, 59);
          if (fin.isBefore(maintenant)) continue; // traitement terminé
        }
        for (var i = 0; i < t.heuresRappel.length && i < 9; i++) {
          final heure = lireHeure(t.heuresRappel[i]);
          if (heure == null) continue;
          if (!permissionDemandee) {
            await _demanderPermission();
            permissionDemandee = true;
          }
          await _plugin.zonedSchedule(
            _identifiant(t.id!, i),
            'C\'est l\'heure de votre traitement',
            '${t.medicament} · ${t.posologie}',
            _prochaineOccurrence(heure.$1, heure.$2, t.dateDebut),
            _details,
            // Inexact : pas besoin de la permission « alarmes exactes ».
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            // time = se répète chaque jour à la même heure.
            matchDateTimeComponents: DateTimeComponents.time,
          );
        }
      }
    } catch (_) {
      // Notifications indisponibles (émulateur, permission refusée…) : on continue.
    }
  }

  /// À appeler à la déconnexion : plus aucun rappel pour ce téléphone.
  Future<void> toutAnnuler() async {
    try {
      await _initialiser();
      await _plugin.cancelAll();
    } catch (_) {}
  }
}
