// s09 · Mission : accepter (transaction), changer le statut, ticket d'achat.
// Mise en page conforme à la maquette « 3_statut_et_ticket ».
import 'dart:convert';
import 'dart:typed_data';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/mission_service.dart';
import '../../theme.dart';
import 'widgets_intervenant.dart';
import '../../widgets/etat_erreur.dart';

class MissionScreen extends StatefulWidget {
  const MissionScreen({super.key, required this.id});
  final String id;
  @override
  State<MissionScreen> createState() => _MissionScreenState();
}

class _MissionScreenState extends State<MissionScreen> {
  final _service = MissionService();
  late final _flux = _service.suivre(widget.id); // créé une seule fois
  bool _occupe = false;

  Future<void> _action(Future<void> Function() f, String ok) async {
    setState(() => _occupe = true);
    try {
      await f();
      if (mounted) afficherMessage(context, ok);
    } on DemandeDejaPriseException catch (e) {
      if (mounted) afficherMessage(context, e.toString());
    } catch (e) {
      if (mounted) afficherMessage(context, messageErreur(e));
    } finally {
      if (mounted) setState(() => _occupe = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Mission')),
      body: StreamBuilder<BesoinVue?>(
        stream: _flux,
        builder: (context, snap) {
          if (snap.hasError) return ErreurFirestore(snap.error);
          if (!snap.hasData) {
            return snap.connectionState == ConnectionState.waiting
                ? const Center(child: CircularProgressIndicator())
                : const Center(child: Text('Demande introuvable.'));
          }
          final b = snap.data!;
          final estMienne = b.intervenantId == _service.uid;
          final suivant = MissionService.statutSuivant(b.statut);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Text(b.categorie,
                        style: textes.headlineMedium
                            ?.copyWith(fontSize: 36, fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(width: 8),
                  StatutPuce(b.statut),
                ],
              ),
              const SizedBox(height: 12),
              Text(b.description, style: textes.bodyLarge),
              const SizedBox(height: 8),
              Text(b.estBenevole
                  ? 'Bénévolat'
                  : 'Budget : ${b.budget?.toStringAsFixed(0) ?? '-'} DT'),
              const SizedBox(height: 12),
              if (b.statut == 'enAttente')
                BoutonLarge(
                  icone: Icons.check,
                  texte: 'Accepter cette demande',
                  onPressed: _occupe
                      ? null
                      : () => _action(
                          () => _service.accepter(b.id), 'Demande acceptée.'),
                )
              else if (!estMienne)
                const Text('Cette demande est prise par un autre intervenant.')
              else ...[
                if (suivant != null)
                  BoutonLarge(
                    icone: b.statut == 'accepte'
                        ? Icons.play_arrow
                        : Icons.flag,
                    texte: b.statut == 'accepte'
                        ? 'Démarrer la mission'
                        : 'Terminer la mission',
                    onPressed: _occupe
                        ? null
                        : () => _action(
                            () => _service.changerStatut(b.id, suivant),
                            'Statut mis à jour.'),
                  ),
                const SizedBox(height: 12),
                // Le même chat que la personne aidée (besoins/{id}/messages).
                BoutonContour(
                  icone: Icons.chat_bubble_outline,
                  texte: 'Discuter avec la personne',
                  onPressed: () =>
                      context.push('${GoRouterState.of(context).uri.path}/chat'),
                ),
                const SizedBox(height: 20),
                _SectionTicket(besoin: b, service: _service, onAction: _action),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _SectionTicket extends StatefulWidget {
  const _SectionTicket(
      {required this.besoin, required this.service, required this.onAction});
  final BesoinVue besoin;
  final MissionService service;
  final Future<void> Function(Future<void> Function(), String) onAction;
  @override
  State<_SectionTicket> createState() => _SectionTicketState();
}

class _SectionTicketState extends State<_SectionTicket> {
  late final TextEditingController _montant;
  XFile? _photo;

  @override
  void initState() {
    super.initState();
    // Pré-remplit avec le montant déjà enregistré (ex. « 14,5 »).
    final m = widget.besoin.ticketMontant;
    _montant = TextEditingController(
        text: m == null ? '' : m.toString().replaceAll('.', ','));
  }

  @override
  void dispose() {
    _montant.dispose();
    super.dispose();
  }

  Future<void> _photographier(bool galerie) async {
    try {
      final p = await widget.service.prendrePhotoTicket(galerie: galerie);
      if (p != null && mounted) setState(() => _photo = p);
    } catch (_) {
      // Ex. appareil photo absent (PC Windows) : on propose la galerie.
      if (mounted) {
        afficherMessage(
            context,
            galerie
                ? 'Impossible d\'ouvrir la galerie.'
                : 'Appareil photo indisponible, utilisez « Galerie ».');
      }
    }
  }

  Future<void> _voirPhoto() async {
    Uint8List? octets;
    if (_photo != null) {
      octets = await _photo!.readAsBytes();
    } else {
      final b64 = await widget.service.ticketBase64(widget.besoin.id);
      if (b64 != null) octets = base64Decode(b64);
    }
    if (octets == null || !mounted) return;
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Image.memory(octets!, semanticLabel: "Photo du ticket d'achat"),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.besoin;
    final textes = Theme.of(context).textTheme;
    final photoPrete = _photo != null || b.aTicket;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: SanadCouleurs.blanc,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: SanadCouleurs.noir, width: 2.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.receipt_long, size: 30),
            const SizedBox(width: 16),
            Text("Ticket d'achat",
                style: textes.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 16),
          if (b.ticketMontant != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('Enregistré : ${b.ticketMontant!.toStringAsFixed(3)} DT',
                  style: textes.bodyLarge),
            ),
          TextField(
            controller: _montant,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: textes.bodyLarge,
            decoration: InputDecoration(
              labelText: 'Montant (DT)',
              prefixIcon: const Icon(Icons.payments_outlined, size: 30),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              border: _bordure(2.5),
              enabledBorder: _bordure(2.5),
              focusedBorder: _bordure(3.5),
            ),
          ),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: BoutonContour(
                icone: Icons.photo_camera_outlined,
                texte: 'Photo',
                onPressed: () => _photographier(false),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: BoutonContour(
                icone: Icons.image,
                texte: 'Galerie',
                onPressed: () => _photographier(true),
              ),
            ),
          ]),
          if (photoPrete)
            InkWell(
              onTap: _voirPhoto,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(children: [
                  const Icon(Icons.check, color: SanadCouleurs.vert, size: 32),
                  const SizedBox(width: 12),
                  Text('Photo prête', style: textes.bodyLarge),
                ]),
              ),
            )
          else
            const SizedBox(height: 12),
          BoutonLarge(
            icone: Icons.save,
            texte: 'Enregistrer le ticket',
            onPressed: () {
              final m = double.tryParse(_montant.text.replaceAll(',', '.'));
              if (m == null || m <= 0) {
                afficherMessage(context, 'Saisissez un montant valide.');
                return;
              }
              widget.onAction(
                () => widget.service.enregistrerTicket(
                    besoinId: b.id, montant: m, photo: _photo),
                'Ticket enregistré.',
              );
            },
          ),
        ],
      ),
    );
  }

  OutlineInputBorder _bordure(double largeur) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(32),
        borderSide: BorderSide(color: SanadCouleurs.noir, width: largeur),
      );
}
