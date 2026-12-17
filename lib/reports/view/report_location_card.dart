import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

/// Enlace de navegación para llegar al punto del reporte.
Uri directionsUri(double latitude, double longitude) => Uri.https(
  'www.google.com',
  '/maps/dir/',
  {'api': '1', 'destination': '$latitude,$longitude'},
);

/// Minimapa con la ubicación exacta del reporte y botón «Cómo llegar».
///
/// Evita que una cuadrilla vaya a una colonia equivocada: ve el punto en el
/// mapa y abre la navegación del teléfono.
class ReportLocationCard extends StatelessWidget {
  const ReportLocationCard({
    super.key,
    required this.latitude,
    required this.longitude,
    this.title = 'Ubicación del reporte',
    this.showDirections = true,
  });

  final double latitude;
  final double longitude;
  final String title;
  final bool showDirections;

  Future<void> _openDirections(BuildContext context) async {
    final opened = await launchUrl(
      directionsUri(latitude, longitude),
      mode: LaunchMode.externalApplication,
    ).catchError((_) => false);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir la navegación.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final point = LatLng(latitude, longitude);
    final colors = Theme.of(context).colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 170,
            child: FlutterMap(
              options: MapOptions(
                initialCenter: point,
                initialZoom: 17,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.pinchZoom | InteractiveFlag.drag,
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.zitaconecta.app',
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: point,
                      width: 44,
                      height: 44,
                      alignment: Alignment.topCenter,
                      child: Icon(
                        Icons.location_on,
                        size: 44,
                        color: colors.error,
                      ),
                    ),
                  ],
                ),
                const SimpleAttributionWidget(
                  source: Text('OpenStreetMap contributors'),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.location_on_outlined),
            title: Text(title),
            subtitle: Text(
              '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}',
            ),
          ),
          if (showDirections)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: FilledButton.tonalIcon(
                onPressed: () => _openDirections(context),
                icon: const Icon(Icons.directions_outlined),
                label: const Text('Cómo llegar'),
              ),
            ),
        ],
      ),
    );
  }
}
