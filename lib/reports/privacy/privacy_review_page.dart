import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:zita_conecta/reports/privacy/photo_privacy_service.dart';

/// Muestra la foto con las zonas que se van a difuminar. El ciudadano puede
/// tocar la foto para tapar otra zona o tocar una zona para quitarla.
///
/// Devuelve la foto ya protegida, o `null` si se cancela.
class PrivacyReviewPage extends StatefulWidget {
  const PrivacyReviewPage({
    super.key,
    required this.photo,
    this.service = const PhotoPrivacyService(),
  });

  final Uint8List photo;
  final PhotoPrivacyService service;

  static Future<Uint8List?> open(BuildContext context, Uint8List photo) {
    return Navigator.of(context).push<Uint8List>(
      MaterialPageRoute(builder: (_) => PrivacyReviewPage(photo: photo)),
    );
  }

  @override
  State<PrivacyReviewPage> createState() => _PrivacyReviewPageState();
}

class _PrivacyReviewPageState extends State<PrivacyReviewPage> {
  PrivacyAnalysis? _analysis;
  final _regions = <PrivacyRegion>[];
  bool _failed = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _analyze();
  }

  Future<void> _analyze() async {
    try {
      final analysis = await widget.service.analyze(widget.photo);
      if (!mounted) return;
      setState(() {
        _analysis = analysis;
        _regions.addAll(analysis.regions);
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  int _count(PrivacyRegionKind kind) =>
      _regions.where((region) => region.kind == kind).length;

  String _summary(PrivacyAnalysis analysis) {
    final faces = _count(PrivacyRegionKind.face);
    final plates = _count(PrivacyRegionKind.plate);
    final manual = _count(PrivacyRegionKind.manual);

    final parts = [
      if (faces > 0) faces == 1 ? '1 rostro' : '$faces rostros',
      if (plates > 0) plates == 1 ? '1 placa' : '$plates placas',
      if (manual > 0) manual == 1 ? '1 zona marcada' : '$manual zonas marcadas',
    ];
    if (parts.isNotEmpty) {
      final list = parts.length == 1
          ? parts.single
          : '${parts.sublist(0, parts.length - 1).join(', ')} y ${parts.last}';
      return 'Protegimos $list.';
    }
    return analysis.automatic
        ? 'No encontramos rostros ni placas.'
        : 'En este dispositivo la detección automática no está disponible.';
  }

  void _toggleAt(Offset point, PrivacyAnalysis analysis) {
    final index = _regions.lastIndexWhere(
      (region) => region.rect.contains(point),
    );
    setState(() {
      if (index >= 0) {
        _regions.removeAt(index);
      } else {
        final side = math.min(analysis.width, analysis.height) * 0.2;
        _regions.add(
          PrivacyRegion(
            expandRegion(
              Rect.fromCenter(center: point, width: side, height: side),
              analysis.width,
              analysis.height,
              factor: 0,
            ),
            PrivacyRegionKind.manual,
          ),
        );
      }
    });
  }

  Future<void> _continue(PrivacyAnalysis analysis) async {
    setState(() => _saving = true);
    try {
      final protected = await widget.service.apply(analysis.image, [
        for (final region in _regions) region.rect,
      ]);
      if (mounted) Navigator.pop(context, protected);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo proteger la foto.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final analysis = _analysis;

    return Scaffold(
      appBar: AppBar(title: const Text('Proteger privacidad')),
      body: SafeArea(
        child: switch ((analysis, _failed)) {
          (_, true) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('No se pudo leer la foto. Elige otra.'),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Volver'),
                  ),
                ],
              ),
            ),
          ),
          (null, _) => const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 12),
                Text('Buscando rostros y placas…'),
              ],
            ),
          ),
          (final PrivacyAnalysis ready, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text(
                  _summary(ready),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'Toca la foto para tapar otra zona (una persona, una placa, '
                  'una ventana). Toca un recuadro para quitarlo.',
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: _PhotoWithRegions(
                    analysis: ready,
                    regions: _regions,
                    onTap: _saving ? null : (point) => _toggleAt(point, ready),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: FilledButton.icon(
                  onPressed: _saving ? null : () => _continue(ready),
                  icon: const Icon(Icons.shield_outlined),
                  label: Text(_saving ? 'Protegiendo…' : 'Usar esta foto'),
                ),
              ),
            ],
          ),
        },
      ),
    );
  }
}

class _PhotoWithRegions extends StatelessWidget {
  const _PhotoWithRegions({
    required this.analysis,
    required this.regions,
    required this.onTap,
  });

  final PrivacyAnalysis analysis;
  final List<PrivacyRegion> regions;
  final ValueChanged<Offset>? onTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = math.min(
          constraints.maxWidth / analysis.width,
          constraints.maxHeight / analysis.height,
        );
        final width = analysis.width * scale;
        final height = analysis.height * scale;

        return Center(
          child: SizedBox(
            width: width,
            height: height,
            child: GestureDetector(
              onTapUp: onTap == null
                  ? null
                  : (details) => onTap!(details.localPosition / scale),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Image.memory(analysis.image, fit: BoxFit.fill),
                  ),
                  for (final region in regions)
                    Positioned(
                      left: region.rect.left * scale,
                      top: region.rect.top * scale,
                      width: region.rect.width * scale,
                      height: region.rect.height * scale,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          border: Border.all(color: Colors.white, width: 2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Icon(switch (region.kind) {
                          PrivacyRegionKind.face => Icons.face_retouching_off,
                          PrivacyRegionKind.plate =>
                            Icons.directions_car_outlined,
                          PrivacyRegionKind.manual => Icons.blur_on,
                        }, color: Colors.white),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
