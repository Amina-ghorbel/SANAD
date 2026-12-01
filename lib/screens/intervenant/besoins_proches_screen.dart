// s08 · Besoins près de vous : carte OpenStreetMap + liste + filtre distance.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../services/localisation_service.dart';
import '../../services/mission_service.dart';
import '../../theme.dart';
import 'widgets_intervenant.dart';

class BesoinsProchesScreen extends StatefulWidget {
  const BesoinsProchesScreen({super.key});
  @override
  State<BesoinsProchesScreen> createState() => _BesoinsProchesScreenState();
}

class _BesoinsProchesScreenState extends State<BesoinsProchesScreen> {
  final _service = MissionService();
  Position? _position;
  String? _raison;
  bool _chargementPosition = true;
  double _rayonKm = 5;
  bool _vueCarte = true;

  @override
  void initState() {
    super.initState();
    // LocalisationService ne lève jamais d'exception : position OU raison.
    LocalisationService.positionActuelle().then((r) {
      if (!mounted) return;
      setState(() {
        _position = r.position;
        _raison = r.raison;
        _chargementPosition = false;
      });
      if (r.position != null) _service.majPosition(r.position!);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Besoins près de vous'),
        actions: [
          IconButton(
            tooltip: _vueCarte ? 'Afficher la liste' : 'Afficher la carte',
            iconSize: 28,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: Icon(_vueCarte ? Icons.list : Icons.map),
            onPressed: () => setState(() => _vueCarte = !_vueCarte),
          ),
        ],
      ),
      body: _chargementPosition
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _filtreDistance(),
                if (_position == null)
                  MaterialBanner(
                    content: Text(
                        '${_raison ?? 'Position indisponible.'} Toutes les demandes sont affichées.'),
                    leading: const Icon(Icons.location_off),
                    actions: const [SizedBox.shrink()],
                  ),
                Expanded(
                  child: StreamBuilder<List<BesoinVue>>(
                    stream: _service.besoinsProches(
                        position: _position, rayonKm: _rayonKm),
                    builder: (context, snap) {
                      if (snap.hasError) {
                        return ErreurFirestore(snap.error);
                      }
                      if (!snap.hasData) {
                        return const Center(
                            child: CircularProgressIndicator());
                      }
                      final l = snap.data!;
                      if (l.isEmpty) {
                        return const Center(
                            child: Text('Aucune demande dans ce rayon.'));
                      }
                      return _vueCarte ? _carte(l) : _liste(l);
                    },
                  ),
                ),
              ],
            ),
    );
  }

  Widget _filtreDistance() => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Row(children: [
          const Icon(Icons.social_distance),
          const SizedBox(width: 8),
          Text('Rayon : ${_rayonKm.round()} km'),
          Expanded(
            child: Slider(
              min: 1,
              max: 50,
              divisions: 49,
              value: _rayonKm,
              label: '${_rayonKm.round()} km',
              semanticFormatterCallback: (v) => '${v.round()} kilomètres',
              onChanged: (v) => setState(() => _rayonKm = v),
            ),
          ),
        ]),
      );

  Widget _liste(List<BesoinVue> l) => ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: l.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, i) => _CarteBesoin(besoin: l[i]),
      );

  Widget _carte(List<BesoinVue> l) {
    final centre = _position != null
        ? LatLng(_position!.latitude, _position!.longitude)
        : const LatLng(36.8065, 10.1815); // Tunis par défaut
    final marqueurs = <Marker>[
      for (final b in l.where((b) => b.lieu != null))
        Marker(
          point: LatLng(b.lieu!.latitude, b.lieu!.longitude),
          width: 48,
          height: 48,
          child: Semantics(
            button: true,
            label: 'Demande ${b.categorie}',
            child: GestureDetector(
              onTap: () => _ouvrirFiche(b),
              child: const Icon(Icons.location_on, size: 44, color: SanadCouleurs.corail),
            ),
          ),
        ),
      if (_position != null)
        Marker(
          point: centre,
          width: 32,
          height: 32,
          child: const Icon(Icons.my_location, color: SanadCouleurs.noir),
        ),
    ];
    return FlutterMap(
      options: MapOptions(initialCenter: centre, initialZoom: 13),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'tn.sanad.application',
        ),
        MarkerLayer(markers: marqueurs),
        const RichAttributionWidget(attributions: [
          TextSourceAttribution('© OpenStreetMap contributors'),
        ]),
      ],
    );
  }

  void _ouvrirFiche(BesoinVue b) => showModalBottomSheet(
        context: context,
        builder: (_) => Padding(
          padding: const EdgeInsets.all(16),
          child: _CarteBesoin(besoin: b),
        ),
      );
}

class _CarteBesoin extends StatelessWidget {
  const _CarteBesoin({required this.besoin});
  final BesoinVue besoin;

  @override
  Widget build(BuildContext context) {
    final b = besoin;
    return Card(
      child: InkWell(
        onTap: () => context.push('/besoins/${b.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                CircleAvatar(
                  backgroundColor: couleurCategorie(b.categorie),
                  child: Icon(iconeCategorie(b.categorie),
                      color: SanadCouleurs.noir),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(b.categorie,
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                if (b.distanceKm != null)
                  Text('${b.distanceKm!.toStringAsFixed(1)} km'),
              ]),
              const SizedBox(height: 8),
              Text(b.description, maxLines: 2, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 8),
              Text(b.estBenevole
                  ? 'Bénévolat'
                  : 'Budget : ${b.budget?.toStringAsFixed(0) ?? '-'} DT'),
              const SizedBox(height: 12),
              BoutonLarge(
                icone: Icons.visibility,
                texte: 'Voir la demande',
                onPressed: () => context.push('/besoins/${b.id}'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
