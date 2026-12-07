import 'package:material_ui/material_ui.dart';

import '../models/consentement.dart';
import '../services/sante_service.dart';
import '../theme.dart';
import 'cartes_sante.dart';
import 'sanad_card.dart';

/// La liste des médecins vérifiés, chacun avec un interrupteur :
///   activé  -> accorderConsentement   (le médecin voit le dossier)
///   éteint  -> revoquerConsentement   (accès retiré, trace conservée)
///
/// Utilisée à 2 endroits :
///   - l'onglet « Médecins » de Ma santé ;
///   - la section « Médecins autorisés » du profil (Wala).
class MedecinsAutorises extends StatefulWidget {
  const MedecinsAutorises({super.key, required this.patientId, this.service});

  final String patientId;
  final SanteService? service;

  @override
  State<MedecinsAutorises> createState() => _MedecinsAutorisesState();
}

class _MedecinsAutorisesState extends State<MedecinsAutorises> {
  late final _service = widget.service ?? SanteService();

  // Les flux sont créés une seule fois, pas à chaque reconstruction.
  late final Stream<List<Medecin>> _medecins = _service.medecinsVerifies();
  late final Stream<Set<String>> _autorises = _service.medecinsAutorises(widget.patientId);

  void _basculer(Medecin m, bool autoriser) {
    final ecriture = autoriser
        ? _service.accorderConsentement(widget.patientId, m.id)
        : _service.revoquerConsentement(widget.patientId, m.id);
    // Sans Internet l'écriture attend la connexion : on ne bloque pas l'écran.
    ecriture.catchError((Object _) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Modification impossible.')));
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Medecin>>(
      stream: _medecins,
      builder: (context, snapshotMedecins) {
        if (snapshotMedecins.hasError) {
          return const MessageCarte(
              icone: Icons.error_outline, texte: 'Impossible de charger les médecins.');
        }
        if (!snapshotMedecins.hasData) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator(color: SanadCouleurs.noir)),
          );
        }
        final medecins = snapshotMedecins.data!;
        if (medecins.isEmpty) {
          return const MessageCarte(
              icone: Icons.health_and_safety,
              texte: 'Aucun médecin vérifié pour le moment.');
        }
        return StreamBuilder<Set<String>>(
          stream: _autorises,
          builder: (context, snapshotAutorises) {
            final autorises = snapshotAutorises.data ?? const <String>{};
            return Column(
              children: [
                for (final m in medecins)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _LigneMedecin(
                      medecin: m,
                      autorise: autorises.contains(m.id),
                      onChange: (v) => _basculer(m, v),
                    ),
                  ),
                const MessageCarte(
                  icone: Icons.info_outline,
                  texte: 'Vous pouvez retirer l\'accès à un médecin à tout moment.',
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _LigneMedecin extends StatelessWidget {
  const _LigneMedecin({
    required this.medecin,
    required this.autorise,
    required this.onChange,
  });

  final Medecin medecin;
  final bool autorise;
  final ValueChanged<bool> onChange;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    // TalkBack lit une seule phrase et annonce un interrupteur (activé / désactivé).
    return Semantics(
      container: true,
      excludeSemantics: true,
      toggled: autorise,
      label: 'Accès de ${medecin.nom}, ${medecin.specialite}, à mon dossier médical',
      onTap: () => onChange(!autorise),
      child: SanadCard(
        couleur: autorise ? SanadCouleurs.vert : SanadCouleurs.blanc,
        onTap: () => onChange(!autorise),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: SanadCouleurs.fond,
              foregroundColor: SanadCouleurs.noir,
              child: Text(medecin.initiale, style: textes.titleMedium),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(medecin.nom, style: textes.titleMedium),
                  if (medecin.specialite.isNotEmpty) Text(medecin.specialite),
                  // Icône + texte : l'état n'est jamais indiqué par la couleur seule.
                  Row(
                    children: [
                      Icon(autorise ? Icons.lock_open : Icons.lock, size: 20),
                      const SizedBox(width: 6),
                      Text(autorise ? 'Accès autorisé' : 'Aucun accès'),
                    ],
                  ),
                ],
              ),
            ),
            Switch(value: autorise, onChanged: onChange),
          ],
        ),
      ),
    );
  }
}
