import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:zita_conecta/reports/report_category_catalog.dart';
import 'package:zita_conecta/reports/report_repository.dart';
import 'package:zita_conecta/reports/view/incident_detail_page.dart';

class IncidentsMapPage extends StatefulWidget {
  const IncidentsMapPage({super.key});

  @override
  State<IncidentsMapPage> createState() => _IncidentsMapPageState();
}

class _IncidentsMapPageState extends State<IncidentsMapPage> {
  late final _incidents = ReportRepository().watchPublicIncidents();
  late final _categories = ReportCategoryCatalog().watchNames();
  String? _category;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mapa de incidencias')),
      body: StreamBuilder(
        stream: _incidents,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('No se pudieron cargar las incidencias.'),
            );
          }
          final documents = snapshot.data?.docs;
          if (documents == null) {
            return const Center(child: CircularProgressIndicator());
          }

          final markers = <Marker>[];
          for (final doc in documents) {
            final data = doc.data();
            final location = data['location'];
            final category = data['category'];
            if (location is! GeoPoint ||
                category is! String ||
                (_category != null && category != _category)) {
              continue;
            }

            markers.add(
              Marker(
                point: LatLng(location.latitude, location.longitude),
                width: 48,
                height: 48,
                child: IconButton.filled(
                  tooltip: 'Ver $category',
                  icon: const Icon(Icons.location_on),
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => IncidentDetailPage(
                        incidentId: doc.id,
                        category: category,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: StreamBuilder<List<String>>(
                  stream: _categories,
                  initialData: ReportRepository.categories,
                  builder: (context, catalog) {
                    // Catálogo vigente más las categorías que ya tienen
                    // incidencias publicadas (aunque se hayan eliminado).
                    final options = <String>{
                      ...?catalog.data,
                      for (final doc in documents)
                        if (doc.data()['category'] case final String name) name,
                      ?_category,
                    };
                    return DropdownButton<String>(
                      isExpanded: true,
                      value: _category ?? '',
                      items: [
                        const DropdownMenuItem(
                          value: '',
                          child: Text('Todas las categorías'),
                        ),
                        for (final category in options)
                          DropdownMenuItem(
                            value: category,
                            child: Text(category),
                          ),
                      ],
                      onChanged: (value) => setState(
                        () => _category = value == '' ? null : value,
                      ),
                    );
                  },
                ),
              ),
              if (markers.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(8),
                  child: Text(
                    'No hay incidencias publicadas para este filtro.',
                  ),
                ),
              Expanded(
                child: Stack(
                  children: [
                    FlutterMap(
                      options: const MapOptions(
                        initialCenter: LatLng(19.43657, -100.35639),
                        initialZoom: 14,
                        maxZoom: 19,
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.zitaconecta.app',
                        ),
                        MarkerLayer(markers: markers),
                      ],
                    ),
                    Positioned(
                      right: 4,
                      bottom: 4,
                      child: Material(
                        color: Colors.white,
                        child: TextButton(
                          onPressed: () => launchUrl(
                            Uri.parse(
                              'https://www.openstreetmap.org/copyright',
                            ),
                            mode: LaunchMode.externalApplication,
                          ),
                          child: const Text('© OpenStreetMap contributors'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
