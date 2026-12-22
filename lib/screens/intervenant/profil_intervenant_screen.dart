// Profil intervenant : vérification de la pièce d'identité + note moyenne.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/auth_service.dart';
import '../../services/mission_service.dart';
import '../../theme.dart';
import 'widgets_intervenant.dart';
import '../../widgets/etat_erreur.dart';

class ProfilIntervenantScreen extends StatefulWidget {
  const ProfilIntervenantScreen({super.key});
  @override
  State<ProfilIntervenantScreen> createState() =>
      _ProfilIntervenantScreenState();
}

class _ProfilIntervenantScreenState extends State<ProfilIntervenantScreen> {
  final _service = MissionService();
  late final _fluxProfil = _service.profil();
  late final _fluxNote = _service.noteMoyenne();

  Future<void> _deposer(BuildContext context) async {
    final photo = await ImagePicker().pickImage(
        source: ImageSource.camera, maxWidth: 1000, imageQuality: 60);
    if (photo == null) return;
    try {
      await _service.soumettrePieceIdentite(photo);
      if (context.mounted) {
        afficherMessage(context, 'Pièce envoyée, en attente de vérification.');
      }
    } catch (e) {
      if (context.mounted) afficherMessage(context, messageErreur(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mon profil')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: _fluxProfil,
          builder: (context, snap) {
            final m = snap.data?.data() ?? {};
            final verifie = (m['estVerifie'] ?? false) as bool;
            final aPiece = m['pieceIdentiteDeposee'] == true ||
                m['pieceIdentiteBase64'] != null; // ancien format
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text((m['nom'] ?? 'Intervenant') as String,
                          style: Theme.of(context).textTheme.headlineSmall),
                      const SizedBox(height: 12),
                      Row(children: [
                        Icon(
                            verifie
                                ? Icons.verified
                                : aPiece
                                    ? Icons.hourglass_top
                                    : Icons.gpp_maybe,
                            color: verifie ? SanadCouleurs.vert : SanadCouleurs.corail),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(verifie
                              ? 'Profil vérifié'
                              : aPiece
                                  ? 'Pièce envoyée, vérification en cours'
                                  : "Pièce d'identité à fournir"),
                        ),
                      ]),
                      if (!verifie) ...[
                        const SizedBox(height: 12),
                        BoutonLarge(
                          icone: Icons.badge,
                          texte: aPiece
                              ? "Renvoyer la pièce d'identité"
                              : "Photographier ma pièce d'identité",
                          onPressed: () => _deposer(context),
                        ),
                      ],
                    ]),
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        StreamBuilder<({double? moyenne, int nombre})>(
          stream: _fluxNote,
          builder: (context, snap) {
            final r = snap.data;
            return Card(
              child: ListTile(
                minVerticalPadding: 16,
                leading: const Icon(Icons.star, color: SanadCouleurs.jaune, size: 32),
                title: Text(r?.moyenne == null
                    ? 'Pas encore de note'
                    : '${r!.moyenne!.toStringAsFixed(1)} / 5'),
                subtitle: Text('${r?.nombre ?? 0} avis'),
              ),
            );
          },
        ),
        const SizedBox(height: 24),
        BoutonContour(
          icone: Icons.logout,
          texte: 'Se déconnecter',
          onPressed: () async {
            await AuthService().deconnecter();
            if (context.mounted) context.go('/connexion');
          },
        ),
      ]),
    );
  }
}
