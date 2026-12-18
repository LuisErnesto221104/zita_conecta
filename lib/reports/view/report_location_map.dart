import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

/// Enlace a Google Maps con la ruta hacia el punto del reporte.
Uri directionsUri(double latitude, double longitude) => Uri.https(
  'www.google.com',
  '/maps/dir/',
  {'api': '1', 'destination': '$latitude,$longitude'},
);

/// Minimapa con el punto del reporte, sus coordenadas y un botón
/// «Cómo llegar» que abre la app de mapas del teléfono.
class ReportLocationMap extends StatelessWidget {
  const ReportLocationMap({
    super.key,
    required this.location,
    this.height = 180,
  });

  final GeoPoint location;
  final double height;

  Future<void> _openDirections(BuildContext context) async {
    final opened = await launchUrl(
      directionsUri(location.latitude, location.longitude),
      mode: LaunchMode.externalApplication,
    );
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir la app de mapas.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final point = LatLng(location.latitude, location.longitude);
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: height,
            child: FlutterMap(
              options: MapOptions(
                initialCenter: point,
                initialZoom: 16,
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
                      width: 40,
                      height: 40,
                      alignment: Alignment.topCenter,
                      child: Icon(
                        Icons.location_on,
                        color: colors.error,
                        size: 40,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Icon(Icons.place_outlined, size: 18),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '${location.latitude.toStringAsFixed(6)}, '
                '${location.longitude.toStringAsFixed(6)}',
              ),
            ),
            TextButton.icon(
              onPressed: () => _openDirections(context),
              icon: const Icon(Icons.directions_outlined),
              label: const Text('Cómo llegar'),
            ),
          ],
        ),
      ],
    );
  }
}
