import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

class ReportLocationPickerPage extends StatefulWidget {
  const ReportLocationPickerPage({super.key, this.initialLocation});

  final LatLng? initialLocation;

  @override
  State<ReportLocationPickerPage> createState() =>
      _ReportLocationPickerPageState();
}

class _ReportLocationPickerPageState extends State<ReportLocationPickerPage> {
  static const _cityCenter = LatLng(19.43657, -100.35639);
  late LatLng? _selected = widget.initialLocation;

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Seleccionar ubicación')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text(
              'Acerca el mapa y toca el lugar donde ocurrió la incidencia.',
            ),
          ),
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                FlutterMap(
                  options: MapOptions(
                    initialCenter: widget.initialLocation ?? _cityCenter,
                    initialZoom: widget.initialLocation == null ? 14 : 16,
                    maxZoom: 19,
                    onTap: (_, point) => setState(() => _selected = point),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.zitaconecta.app',
                    ),
                    if (selected != null)
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: selected,
                            width: 44,
                            height: 44,
                            alignment: Alignment.topCenter,
                            child: IgnorePointer(
                              child: Icon(
                                Icons.location_on_rounded,
                                size: 43,
                                color: colors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                Positioned(
                  bottom: 4,
                  right: 4,
                  child: Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    child: TextButton(
                      onPressed: () => launchUrl(
                        Uri.parse('https://www.openstreetmap.org/copyright'),
                        mode: LaunchMode.externalApplication,
                      ),
                      child: const Text('© OpenStreetMap contributors'),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (selected != null) ...[
                    Text(
                      '${selected.latitude.toStringAsFixed(6)}, '
                      '${selected.longitude.toStringAsFixed(6)}',
                    ),
                    const SizedBox(height: 8),
                  ],
                  FilledButton.icon(
                    onPressed: selected == null
                        ? null
                        : () => Navigator.of(context).pop(selected),
                    icon: const Icon(Icons.check),
                    label: const Text('Confirmar ubicación'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
