import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/avis.dart';
import '../../models/besoin.dart';
import '../../models/utilisateur.dart';
import '../../services/avis_service.dart';
import '../../services/besoin_service.dart';
import '../../services/utilisateur_service.dart';
import '../../theme.dart';
import '../../widgets/sanad_button.dart';
import '../../widgets/sanad_card.dart';
import '../../widgets/etat_erreur.dart';

class EvaluerScreen extends StatefulWidget {
  const EvaluerScreen({super.key, required this.besoinId});

  final String besoinId;

  @override
  State<EvaluerScreen> createState() => _EvaluerScreenState();
}

class _EvaluerScreenState extends State<EvaluerScreen> {
  final _avis = AvisService();
  final _commentaire = TextEditingController();
  int _note = 0;
  bool _enCours = false;
  bool _dejaEvalue = false;
  final Set<String> _points = {};

  static const _libelles = ['', 'Très décevant', 'Décevant', 'Correct', 'Très bien', 'Excellent !'];
  static const _pointsForts = ['Ponctuel', 'Aimable', 'Patient', 'Efficace', "À l'écoute"];

  @override
  void initState() {
    super.initState();
    _avis.dejaEvalue(widget.besoinId).then((v) {
      if (mounted) setState(() => _dejaEvalue = v);
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _commentaire.dispose();
    super.dispose();
  }

  Future<void> _envoyer(Besoin besoin) async {
    setState(() => _enCours = true);
    try {
      final ok = await _avis.evaluer(Avis(
        besoinId: widget.besoinId,
        intervenantId: besoin.intervenantId!,
        note: _note,
        commentaire: [
          if (_points.isNotEmpty) _points.join(', '),
          _commentaire.text.trim(),
        ].where((t) => t.isNotEmpty).join(' — '),
      ));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok
            ? 'Merci ! Votre avis est enregistré.'
            : 'La demande n\'est pas terminée : évaluation impossible.'),
      ));
      if (ok) context.pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(messageErreur(e))));
      }
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Évaluer l\'intervenant')),
      body: StreamBuilder<Besoin>(
        stream: BesoinService().suivre(widget.besoinId),
        builder: (context, snapshot) {
          if (snapshot.hasError) return EtatErreur(snapshot.error);
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          final besoin = snapshot.data!;
          final peutEvaluer = besoin.statut == StatutBesoin.termine &&
              besoin.intervenantId != null &&
              !_dejaEvalue;

          if (!peutEvaluer) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  _dejaEvalue
                      ? 'Vous avez déjà évalué cet intervenant. Merci !'
                      : 'Vous pourrez évaluer l\'intervenant quand la demande sera terminée.',
                  textAlign: TextAlign.center,
                  style: textes.bodyLarge,
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              _EnTeteIntervenant(intervenantId: besoin.intervenantId!),
              const SizedBox(height: 16),
              SanadCard(
                child: Column(
                  children: [
                    Text('Comment s\'est passée l\'aide ?', style: textes.titleMedium),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 1; i <= 5; i++)
                          Semantics(
                            button: true,
                            selected: i <= _note,
                            label: '$i étoile${i > 1 ? 's' : ''} sur 5',
                            excludeSemantics: true,
                            child: InkWell(
                              onTap: () => setState(() => _note = i),
                              borderRadius: BorderRadius.circular(24),
                              child: SizedBox(
                                width: SanadMesures.zoneTactileMin + 4,
                                height: SanadMesures.zoneTactileMin + 4,
                                child: Icon(
                                  i <= _note ? Icons.star : Icons.star_border,
                                  size: 40,
                                  color: i <= _note ? SanadCouleurs.orange : SanadCouleurs.noir,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    Text(_note == 0 ? 'Choisissez une note' : '$_note sur 5 · ${_libelles[_note]}',
                        style: textes.bodyLarge),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text('Ce que vous avez apprécié', style: textes.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in _pointsForts)
                    FilterChip(
                      label: Text(p),
                      selected: _points.contains(p),
                      onSelected: (v) =>
                          setState(() => v ? _points.add(p) : _points.remove(p)),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _commentaire,
                minLines: 3,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Commentaire (facultatif)'),
              ),
              const SizedBox(height: 24),
              SanadButton(
                texte: _enCours ? 'Envoi…' : 'Envoyer mon avis',
                icone: Icons.check_circle,
                couleur: SanadCouleurs.vert,
                onPressed: (_note == 0 || _enCours) ? null : () => _envoyer(besoin),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _EnTeteIntervenant extends StatelessWidget {
  const _EnTeteIntervenant({required this.intervenantId});

  final String intervenantId;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return StreamBuilder<Utilisateur?>(
      stream: UtilisateurService().suivre(intervenantId),
      builder: (context, snapshot) {
        final u = snapshot.data;
        final nom = (u == null || u.nom.isEmpty) ? intervenantId : u.nom;
        return SanadCard(
          couleur: SanadCouleurs.vert,
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: SanadCouleurs.blanc,
                child: Text(nom.substring(0, 1).toUpperCase(), style: textes.titleMedium),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Mission terminée avec', style: textes.bodySmall),
                    Text(nom, style: textes.titleMedium),
                  ],
                ),
              ),
              if (u?.estVerifie ?? false) const Icon(Icons.verified),
            ],
          ),
        );
      },
    );
  }
}
