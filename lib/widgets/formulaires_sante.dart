import 'package:material_ui/material_ui.dart';

import '../models/rendez_vous.dart';
import '../models/traitement.dart';
import '../theme.dart';
import 'cartes_sante.dart';
import 'sanad_button.dart';

/// Ouvre le formulaire « Nouveau traitement » ; renvoie null si on annule.
/// Utilisé par le patient (Ma santé) ET par le professionnel (Dossier patient).
Future<Traitement?> demanderTraitement(BuildContext context) =>
    showModalBottomSheet<Traitement>(
      context: context,
      useRootNavigator: true, // passe par-dessus la barre du bas
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: SanadCouleurs.fond,
      builder: (_) => const _FormulaireTraitement(),
    );

/// Ouvre le formulaire « Nouveau rendez-vous » ; renvoie null si on annule.
Future<RendezVous?> demanderRendezVous(BuildContext context) =>
    showModalBottomSheet<RendezVous>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: SanadCouleurs.fond,
      builder: (_) => const _FormulaireRendezVous(),
    );

class _FormulaireTraitement extends StatefulWidget {
  const _FormulaireTraitement();

  @override
  State<_FormulaireTraitement> createState() => _FormulaireTraitementState();
}

class _FormulaireTraitementState extends State<_FormulaireTraitement> {
  final _formulaire = GlobalKey<FormState>();
  final _medicament = TextEditingController();
  final _posologie = TextEditingController();
  final _heures = <String>[];
  DateTime _debut = DateTime.now();
  DateTime? _fin;

  @override
  void dispose() {
    _medicament.dispose();
    _posologie.dispose();
    super.dispose();
  }

  Future<void> _ajouterHeure() async {
    final heure = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 8, minute: 0),
    );
    if (heure == null) return;
    final texte = '${deuxChiffres(heure.hour)}:${deuxChiffres(heure.minute)}';
    if (_heures.contains(texte)) return;
    setState(() => _heures
      ..add(texte)
      ..sort());
  }

  Future<void> _choisirDebut() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _debut,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (date != null) setState(() => _debut = date);
  }

  Future<void> _choisirFin() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _fin ?? _debut,
      firstDate: _debut,
      lastDate: DateTime(2100),
    );
    if (date != null) setState(() => _fin = date);
  }

  void _valider() {
    if (!_formulaire.currentState!.validate()) return;
    Navigator.pop(
      context,
      Traitement(
        medicament: _medicament.text.trim(),
        posologie: _posologie.text.trim(),
        heuresRappel: List<String>.of(_heures),
        dateDebut: _debut,
        dateFin: _fin,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      // viewInsets : le formulaire reste au-dessus du clavier.
      padding: EdgeInsets.fromLTRB(16, 0, 16, 24 + MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _formulaire,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Nouveau traitement', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            TextFormField(
              controller: _medicament,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                  labelText: 'Médicament', prefixIcon: Icon(Icons.medication)),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Entrez le médicament.' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _posologie,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                labelText: 'Posologie',
                hintText: '1 comprimé · 3 fois/jour',
                prefixIcon: Icon(Icons.schedule),
              ),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Entrez la posologie.' : null,
            ),
            const SizedBox(height: 16),
            Semantics(
              header: true,
              child: Text('Heures de rappel', style: Theme.of(context).textTheme.titleMedium),
            ),
            const SizedBox(height: 8),
            if (_heures.isEmpty)
              const Text('Aucun rappel : ajoutez une heure pour être prévenu.')
            else
              Wrap(
                spacing: 8,
                children: [
                  for (final h in _heures)
                    InputChip(
                      label: Text(h),
                      deleteButtonTooltipMessage: 'Retirer le rappel de $h',
                      onDeleted: () => setState(() => _heures.remove(h)),
                    ),
                ],
              ),
            const SizedBox(height: 8),
            SanadButton(
              texte: 'Ajouter une heure',
              icone: Icons.alarm_add,
              couleur: SanadCouleurs.violet,
              // 8 rappels maximum par traitement.
              onPressed: _heures.length >= 8 ? null : _ajouterHeure,
            ),
            const SizedBox(height: 16),
            SanadButton(
              texte: 'Début : ${formaterDate(_debut)}',
              icone: Icons.calendar_today,
              couleur: SanadCouleurs.blanc,
              onPressed: _choisirDebut,
            ),
            const SizedBox(height: 8),
            SanadButton(
              texte: _fin == null ? 'Date de fin (facultatif)' : 'Fin : ${formaterDate(_fin!)}',
              icone: Icons.event_busy,
              couleur: SanadCouleurs.blanc,
              onPressed: _choisirFin,
            ),
            if (_fin != null)
              TextButton.icon(
                onPressed: () => setState(() => _fin = null),
                icon: const Icon(Icons.close),
                label: const Text('Retirer la date de fin'),
              ),
            const SizedBox(height: 16),
            SanadButton(
              texte: 'Enregistrer le traitement',
              icone: Icons.check,
              couleur: SanadCouleurs.vert,
              onPressed: _valider,
            ),
          ],
        ),
      ),
    );
  }
}

class _FormulaireRendezVous extends StatefulWidget {
  const _FormulaireRendezVous();

  @override
  State<_FormulaireRendezVous> createState() => _FormulaireRendezVousState();
}

class _FormulaireRendezVousState extends State<_FormulaireRendezVous> {
  final _formulaire = GlobalKey<FormState>();
  final _motif = TextEditingController();
  final _lieu = TextEditingController();
  DateTime _date = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _heure = const TimeOfDay(hour: 9, minute: 0);

  @override
  void dispose() {
    _motif.dispose();
    _lieu.dispose();
    super.dispose();
  }

  Future<void> _choisirDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime(2100),
    );
    if (date != null) setState(() => _date = date);
  }

  Future<void> _choisirHeure() async {
    final heure = await showTimePicker(context: context, initialTime: _heure);
    if (heure != null) setState(() => _heure = heure);
  }

  void _valider() {
    if (!_formulaire.currentState!.validate()) return;
    Navigator.pop(
      context,
      RendezVous(
        dateHeure: DateTime(_date.year, _date.month, _date.day, _heure.hour, _heure.minute),
        lieu: _lieu.text.trim(),
        motif: _motif.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 24 + MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _formulaire,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Nouveau rendez-vous', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            TextFormField(
              controller: _motif,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                  labelText: 'Motif', hintText: 'Consultation générale', prefixIcon: Icon(Icons.edit_note)),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Entrez le motif.' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _lieu,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                  labelText: 'Lieu', hintText: 'Cabinet médical', prefixIcon: Icon(Icons.place)),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Entrez le lieu.' : null,
            ),
            const SizedBox(height: 16),
            SanadButton(
              texte: 'Date : ${formaterDate(_date)}',
              icone: Icons.calendar_today,
              couleur: SanadCouleurs.blanc,
              onPressed: _choisirDate,
            ),
            const SizedBox(height: 8),
            SanadButton(
              texte: 'Heure : ${deuxChiffres(_heure.hour)}:${deuxChiffres(_heure.minute)}',
              icone: Icons.access_time,
              couleur: SanadCouleurs.blanc,
              onPressed: _choisirHeure,
            ),
            const SizedBox(height: 16),
            SanadButton(
              texte: 'Enregistrer le rendez-vous',
              icone: Icons.check,
              couleur: SanadCouleurs.vert,
              onPressed: _valider,
            ),
          ],
        ),
      ),
    );
  }
}
