// Tests du module Santé : calcul des rappels et verrou du consentement.
// Les écrans sont testés avec un FAUX service (sans Firebase).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:sanad_application/models/rendez_vous.dart';
import 'package:sanad_application/models/traitement.dart';
import 'package:sanad_application/screens/professionnel/dossier_patient_screen.dart';
import 'package:sanad_application/services/rappel_service.dart';
import 'package:sanad_application/services/sante_service.dart';
import 'package:sanad_application/theme.dart';

class FauxSante extends SanteService {
  FauxSante({required this.autorise});

  final bool autorise;

  @override
  Stream<bool> suivreConsentement(String patientId, String proId) =>
      Stream.value(autorise);

  @override
  Future<String> nomDe(String uid) async => 'Sami Ben Ali';

  @override
  Stream<List<Traitement>> traitements(String patientId) => Stream.value([
        Traitement(
          id: 't1',
          medicament: 'Paracétamol',
          posologie: '1 comprimé · 3 fois/jour',
          heuresRappel: const ['08:00', '14:00'],
          dateDebut: DateTime(2026, 9, 12),
        ),
      ]);

  @override
  Stream<List<RendezVous>> rendezVous(String patientId) => Stream.value(const []);

  @override
  Stream<DateTime?> derniereMiseAJour(String patientId) => Stream.value(null);
}

Traitement _traitement({List<String>? heures, DateTime? fin}) => Traitement(
      id: 't1',
      medicament: 'Paracétamol',
      posologie: '1 comprimé',
      heuresRappel: heures ?? const ['08:00', '14:00'],
      dateDebut: DateTime(2026, 12, 1),
      dateFin: fin,
    );

void main() {
  group('lireHeure', () {
    test('lit une heure valide', () => expect(lireHeure('14:30'), (14, 30)));
    test('refuse une heure invalide', () {
      expect(lireHeure('25:00'), isNull);
      expect(lireHeure('14h30'), isNull);
    });
  });

  group('rappelsAVenir', () {
    final maintenant = DateTime(2026, 12, 7, 10, 0);

    test('aujourd\'hui puis demain, dans l\'ordre', () {
      final r = rappelsAVenir([_traitement()], maintenant);
      expect(r.map((p) => p.quand).toList(), [
        DateTime(2026, 12, 7, 14, 0),
        DateTime(2026, 12, 8, 8, 0),
        DateTime(2026, 12, 8, 14, 0),
      ]);
    });

    test('s\'arrête à la date de fin', () {
      final r = rappelsAVenir([_traitement(fin: DateTime(2026, 12, 7))], maintenant);
      expect(r.map((p) => p.quand).toList(), [DateTime(2026, 12, 7, 14, 0)]);
    });

    test('ignore les heures invalides', () {
      final r = rappelsAVenir([_traitement(heures: ['25:99'])], maintenant);
      expect(r, isEmpty);
    });
  });

  group('Dossier patient : le consentement est vérifié avant tout', () {
    Future<void> ouvrir(WidgetTester tester, {required bool autorise}) async {
      await tester.pumpWidget(MaterialApp(
        theme: sanadTheme(),
        home: DossierPatientScreen(
          patientId: 'patient-1',
          proId: 'pro-1',
          sante: FauxSante(autorise: autorise),
        ),
      ));
      await tester.pumpAndSettle();
    }

    testWidgets('sans consentement : accès refusé, aucun traitement affiché',
        (tester) async {
      await ouvrir(tester, autorise: false);
      expect(find.textContaining('Accès non autorisé'), findsOneWidget);
      expect(find.text('Paracétamol'), findsNothing);
    });

    testWidgets('avec consentement : le dossier s\'affiche', (tester) async {
      await ouvrir(tester, autorise: true);
      expect(find.textContaining('Accès non autorisé'), findsNothing);
      expect(find.text('Paracétamol'), findsOneWidget);
    });
  });
}
