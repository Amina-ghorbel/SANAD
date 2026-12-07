import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../demo.dart';
import '../../models/consentement.dart';
import '../../services/auth_service.dart';
import '../../services/sante_service.dart';
import '../../theme.dart';
import '../../widgets/cartes_sante.dart';
import '../../widgets/sanad_card.dart';

/// Onglet « Patients » du professionnel (maquette s10) : uniquement les
/// patients dont le consentement est ACTIF.
class MesPatientsScreen extends StatefulWidget {
  const MesPatientsScreen({super.key, this.auth, this.sante});

  final AuthService? auth;
  final SanteService? sante;

  @override
  State<MesPatientsScreen> createState() => _MesPatientsScreenState();
}

class _MesPatientsScreenState extends State<MesPatientsScreen> {
  late final _auth = widget.auth ?? AuthService();
  late final _service = widget.sante ?? SanteService();

  // En mode démo (professionnel non connecté), identifiant de demo.dart.
  late final String _uid = _auth.session?.uid ?? idProfessionnelDemo;

  late final Stream<List<PatientAutorise>> _patients = _service.mesPatients(_uid);

  final _recherche = TextEditingController();
  String _filtre = '';

  @override
  void dispose() {
    _recherche.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mes patients')),
      body: StreamBuilder<List<PatientAutorise>>(
        stream: _patients,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ListView(padding: const EdgeInsets.all(16), children: const [
              MessageCarte(
                  icone: Icons.error_outline, texte: 'Impossible de charger vos patients.'),
            ]);
          }
          if (!snapshot.hasData) {
            return const Center(
                child: CircularProgressIndicator(color: SanadCouleurs.noir));
          }
          final visibles = snapshot.data!
              .where((p) => p.nom.toLowerCase().contains(_filtre.toLowerCase()))
              .toList();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextField(
                controller: _recherche,
                onChanged: (v) => setState(() => _filtre = v.trim()),
                decoration: const InputDecoration(
                  labelText: 'Rechercher un patient',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              const SizedBox(height: 16),
              if (snapshot.data!.isEmpty)
                const MessageCarte(
                    icone: Icons.lock,
                    texte:
                        'Aucun patient pour l\'instant. Un patient apparaît ici quand il vous autorise à voir son dossier.')
              else if (visibles.isEmpty)
                const MessageCarte(icone: Icons.search_off, texte: 'Aucun patient trouvé.')
              else
                for (final p in visibles)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _CartePatient(p),
                  ),
              const SizedBox(height: 4),
              const MessageCarte(
                icone: Icons.info_outline,
                texte: 'Le patient peut retirer son autorisation à tout moment.',
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CartePatient extends StatelessWidget {
  const _CartePatient(this.patient);

  final PatientAutorise patient;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return SanadCard(
      onTap: () => context.push('/patients/${patient.id}'),
      descriptionTalkBack: 'Patient ${patient.nom}. Accès autorisé. Ouvrir le dossier.',
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: SanadCouleurs.fond,
            foregroundColor: SanadCouleurs.noir,
            child: Text(patient.initiale, style: textes.titleMedium),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(patient.nom, style: textes.titleMedium),
                if (patient.telephone.isNotEmpty) Text(patient.telephone),
                const Row(
                  children: [
                    Icon(Icons.lock_open, size: 20),
                    SizedBox(width: 6),
                    Text('Accès autorisé'),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, size: 28),
        ],
      ),
    );
  }
}
