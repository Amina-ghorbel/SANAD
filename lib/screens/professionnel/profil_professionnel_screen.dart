import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../demo.dart';
import '../../models/consentement.dart';
import '../../models/utilisateur.dart';
import '../../services/auth_service.dart';
import '../../services/sante_service.dart';
import '../../services/utilisateur_service.dart';
import '../../theme.dart';
import '../../widgets/cartes_sante.dart';
import '../../widgets/sanad_button.dart';
import '../../widgets/sanad_card.dart';

/// Profil du professionnel de santé : identité, spécialité, statut de
/// vérification, nombre de patients autorisés et déconnexion.
class ProfilProfessionnelScreen extends StatefulWidget {
  const ProfilProfessionnelScreen({super.key, this.auth, this.utilisateurs, this.sante});

  final AuthService? auth;
  final UtilisateurService? utilisateurs;
  final SanteService? sante;

  @override
  State<ProfilProfessionnelScreen> createState() => _ProfilProfessionnelScreenState();
}

class _ProfilProfessionnelScreenState extends State<ProfilProfessionnelScreen> {
  late final _auth = widget.auth ?? AuthService();
  late final _utilisateurs = widget.utilisateurs ?? UtilisateurService();
  late final _sante = widget.sante ?? SanteService();

  late final Session? _session = _auth.session;
  late final String _uid = _session?.uid ?? idProfessionnelDemo;

  late final Stream<Utilisateur?> _profil = _utilisateurs.suivre(_uid);
  late final Stream<List<PatientAutorise>> _patients = _sante.mesPatients(_uid);

  Future<void> _deconnecter() async {
    if (_session != null) await _auth.deconnecter();
    if (mounted) context.go('/connexion');
  }

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Profil professionnel')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          StreamBuilder<Utilisateur?>(
            stream: _profil,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const MessageCarte(
                    icone: Icons.error_outline, texte: 'Impossible de charger le profil.');
              }
              final u = snapshot.data;
              final specialite = (u?.specialite ?? '').trim();
              return MessageCarteTitre(
                titre: u?.nom ?? 'Profil non renseigné',
                icone: Icons.medical_services,
                lignes: [
                  if (specialite.isNotEmpty) Text(specialite),
                  if ((u?.telephone ?? _session?.telephone ?? '').isNotEmpty)
                    Text(u?.telephone ?? _session!.telephone),
                  if (_session == null) const Text('Mode démo'),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          StreamBuilder<Utilisateur?>(
            stream: _profil,
            builder: (context, snapshot) {
              final verifie = snapshot.data?.estVerifie ?? false;
              return SanadCard(
                couleur: verifie ? SanadCouleurs.vert : SanadCouleurs.jaune,
                child: Row(
                  children: [
                    Icon(verifie ? Icons.verified : Icons.hourglass_top, size: 28),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(verifie
                          ? 'Compte vérifié : les patients peuvent vous autoriser.'
                          : 'Compte en attente de vérification par un administrateur.'),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          Semantics(header: true, child: Text('Mes patients', style: textes.titleLarge)),
          const SizedBox(height: 12),
          StreamBuilder<List<PatientAutorise>>(
            stream: _patients,
            builder: (context, snapshot) {
              final n = snapshot.data?.length;
              return MessageCarte(
                icone: Icons.groups,
                texte: n == null
                    ? 'Chargement…'
                    : n == 0
                        ? 'Aucun patient ne vous a encore autorisé.'
                        : '$n patient${n > 1 ? 's' : ''} vous ${n > 1 ? 'ont' : 'a'} autorisé.',
              );
            },
          ),
          const SizedBox(height: 24),
          SanadButton(
            texte: _session == null ? 'Se connecter' : 'Se déconnecter',
            icone: _session == null ? Icons.login : Icons.logout,
            couleur: SanadCouleurs.blanc,
            onPressed: _deconnecter,
          ),
        ],
      ),
    );
  }
}
