import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:zita_conecta/reports/incident_repository.dart';
import 'package:zita_conecta/reports/privacy/privacy_review_page.dart';
import 'package:zita_conecta/reports/report_assistant.dart';
import 'package:zita_conecta/reports/report_category_catalog.dart';
import 'package:zita_conecta/reports/report_folio.dart';
import 'package:zita_conecta/reports/report_repository.dart';
import 'package:zita_conecta/reports/view/offline_status_banner.dart';
import 'package:zita_conecta/reports/view/report_location_picker_page.dart';

class NewReportPage extends StatefulWidget {
  const NewReportPage({
    super.key,
    required this.userId,
    this.assistant,
    this.editReportId,
    this.initialReport,
  });

  final String userId;
  final ReportAssistant? assistant;

  final String? editReportId;
  final Map<String, dynamic>? initialReport;

  @override
  State<NewReportPage> createState() => _NewReportPageState();
}

class _NewReportPageState extends State<NewReportPage> {
  static const _maxPhotoBytes = 307200;

  final _repository = ReportRepository();
  final _picker = ImagePicker();
  final _description = TextEditingController();
  late final _categories = ReportCategoryCatalog().watchNames();
  late final _assistant = widget.assistant ?? ReportAssistant();

  String? _category;
  Uint8List? _photo;
  Uint8List? _currentPhoto;
  LatLng? _location;
  bool _selectedOnMap = false;
  bool _locating = false;
  bool _choosingLocation = false;
  bool _pickingPhoto = false;
  bool _saving = false;

  bool _analyzing = false;
  int _analysisId = 0;
  ReportSuggestion? _suggestion;
  bool _suggestionApplied = false;
  bool _aiFlagged = false;

  bool get _busy => _locating || _choosingLocation || _pickingPhoto || _saving;
  bool get _editing => widget.editReportId != null;

  @override
  void initState() {
    super.initState();
    final report = widget.initialReport;
    if (report == null) return;

    _category = report['category'] as String?;
    _description.text = (report['description'] as String?) ?? '';
    final location = report['location'];
    if (location is GeoPoint) {
      _location = LatLng(location.latitude, location.longitude);
      _selectedOnMap = true;
    }
    final reportId = widget.editReportId;
    if (reportId != null) {
      _repository.getInitialPhoto(reportId).then((bytes) {
        if (mounted) setState(() => _currentPhoto = bytes);
      }, onError: (_) {});
    }
  }

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickPhoto(ImageSource source) async {
    if (_busy) return;
    setState(() => _pickingPhoto = true);

    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 50,
      );
      if (file == null || !mounted) return;

      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.isEmpty) {
        _showMessage('Selecciona una foto válida.');
        return;
      }

      final protected = await PrivacyReviewPage.open(context, bytes);
      if (protected == null || !mounted) return;

      if (protected.length > _maxPhotoBytes) {
        _showMessage('Selecciona una foto válida de hasta 300 KB.');
        return;
      }

      _setPhoto(protected);
    } catch (_) {
      if (mounted) _showMessage('No se pudo obtener la fotografía.');
    } finally {
      if (mounted) setState(() => _pickingPhoto = false);
    }
  }

  void _setPhoto(Uint8List bytes) {
    setState(() {
      _photo = bytes;
      _suggestion = null;
      _suggestionApplied = false;
      _aiFlagged = false;
    });
    _analyzePhoto(bytes);
  }

  Future<List<String>> _currentCategories() async {
    try {
      return await ReportCategoryCatalog().watchNames().first.timeout(
        const Duration(seconds: 3),
      );
    } catch (_) {
      return defaultReportCategories;
    }
  }

  Future<void> _analyzePhoto(Uint8List bytes) async {
    final id = ++_analysisId;
    setState(() => _analyzing = true);

    final categories = await _currentCategories();
    final suggestion = await _assistant.suggest(
      photo: bytes,
      categories: categories,
    );
    if (!mounted || id != _analysisId) return;

    setState(() {
      _analyzing = false;
      _suggestion = suggestion;
    });
  }

  void _applySuggestion(ReportSuggestion suggestion) {
    setState(() {
      if (suggestion.category != null) _category = suggestion.category;
      if (suggestion.description.isNotEmpty &&
          _description.text.trim().isEmpty) {
        _description.text = suggestion.description;
      }
      _suggestionApplied = true;
    });
  }

  void _discardRejectedPhoto() {
    _analysisId++;
    setState(() {
      _photo = null;
      _suggestion = null;
      _analyzing = false;
    });
  }

  Future<void> _useCurrentLocation() async {
    if (_busy) return;
    setState(() => _locating = true);

    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (mounted) {
          _showMessage(
            'Activa la ubicación del teléfono o elige un punto en el mapa.',
          );
        }
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (!mounted) return;

      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        _showMessage(
          'Puedes dar permiso de ubicación o seleccionar el punto en el mapa.',
        );
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 30),
        ),
      );
      if (!mounted) return;

      setState(() {
        _location = LatLng(position.latitude, position.longitude);
        _selectedOnMap = false;
      });
    } catch (_) {
      if (mounted) {
        _showMessage('No se pudo obtener tu ubicación. Puedes usar el mapa.');
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _chooseLocationOnMap() async {
    if (_busy) return;
    setState(() => _choosingLocation = true);

    try {
      final selected = await Navigator.of(context).push<LatLng>(
        MaterialPageRoute<LatLng>(
          builder: (_) => ReportLocationPickerPage(initialLocation: _location),
        ),
      );
      if (selected == null || !mounted) return;

      setState(() {
        _location = selected;
        _selectedOnMap = true;
      });
    } finally {
      if (mounted) setState(() => _choosingLocation = false);
    }
  }

  Future<bool> _shouldCreateReport(String category, LatLng location) async {
    final List<({String id, double meters, int count})> matches;
    try {
      matches = await _repository
          .findNearbyIncidents(
            category: category,
            latitude: location.latitude,
            longitude: location.longitude,
          )
          .timeout(const Duration(seconds: 4));
    } on TimeoutException {
      return true;
    } on FirebaseException catch (error) {
      if (error.code == 'unavailable' || error.code == 'deadline-exceeded') {
        return true;
      }
      rethrow;
    }

    if (!mounted) return false;
    if (matches.isEmpty) return true;

    final mine = await _repository.myReportIds(widget.userId);
    matches.removeWhere((match) => mine.contains(match.id));
    if (!mounted) return false;
    if (matches.isEmpty) return true;

    final selected = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('¿Es la misma incidencia?'),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final match in matches)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('$category · a unos ${match.meters.round()} m'),
                subtitle: Text('${match.count} confirmaciones'),
                trailing: const Icon(Icons.add_circle_outline),
                onTap: () => Navigator.pop(dialogContext, match.id),
              ),
            const Text('Toca una incidencia para indicar «También me afecta».'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, ''),
            child: const Text('Crear otro reporte'),
          ),
        ],
      ),
    );

    if (selected == null || !mounted) return false;
    if (selected.isEmpty) return true;

    try {
      final added = await _repository.confirmAffected(
        incidentId: selected,
        userId: widget.userId,
      );
      if (!mounted) return false;

      _showMessage(
        added
            ? 'Confirmación registrada.'
            : 'Ya habías confirmado esta incidencia.',
      );
      Navigator.pop(context);
    } on StateError {
      if (mounted) {
        _showMessage(
          'La incidencia ya está cerrada. Puedes enviar tu reporte.',
        );
      }
    }

    return false;
  }

  Future<void> _saveReport() async {
    if (_busy) return;

    final category = _category;
    final location = _location;
    final photo = _photo;
    final description = _description.text.trim();

    if (category == null) {
      _showMessage('Selecciona una categoría.');
      return;
    }
    if (description.length < 10) {
      _showMessage('Escribe una descripción de al menos 10 caracteres.');
      return;
    }
    if (photo == null && !_editing) {
      _showMessage('Agrega una fotografía.');
      return;
    }
    final suggestion = _suggestion;
    if (suggestion != null && !suggestion.valid && !_aiFlagged) {
      _showMessage('Revisa el aviso sobre la fotografía antes de enviar.');
      return;
    }
    if (location == null) {
      _showMessage('Selecciona la ubicación de la incidencia.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _saving = true);

    try {
      if (await _isDuplicate(category, location) || !mounted) return;

      if (_editing) {
        await _resubmit(category, description, location, photo);
        return;
      }

      final shouldCreate = await _shouldCreateReport(category, location);
      if (!shouldCreate || !mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      final folio = await _repository.createReport(
        userId: widget.userId,
        category: category,
        description: description,
        latitude: location.latitude,
        longitude: location.longitude,
        image: photo!,
        suggestedPriority: suggestion?.valid == true
            ? suggestion?.priority
            : null,
        aiFlagged: _aiFlagged,
        onSyncError: (_) {
          if (messenger.mounted) {
            messenger.showSnackBar(
              const SnackBar(
                content: Text(
                  'Firebase rechazó el envío. Vuelve a crear el reporte.',
                ),
              ),
            );
          }
        },
      );
      if (!mounted) return;

      final online = await Connectivity().checkConnectivity().then(
        hasNetwork,
        onError: (_) => true,
      );
      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Reporte guardado'),
          content: Text(
            'Tu folio es:\n${friendlyFolioFromStored(folio)}\n\n'
            '${online ? 'Consulta Mis reportes para ver si está pendiente o recibido.' : 'Estás sin conexión: el reporte quedó guardado en el teléfono y se enviará solo al recuperar la señal. No necesitas volver a crearlo.'}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Aceptar'),
            ),
          ],
        ),
      );
      if (mounted) Navigator.pop(context);
    } on FirebaseException catch (error) {
      if (mounted) {
        _showMessage('No se pudo registrar el reporte (${error.code}).');
      }
    } catch (_) {
      if (mounted) _showMessage('No se pudo registrar el reporte.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<bool> _isDuplicate(String category, LatLng location) async {
    final String? duplicateId;
    try {
      duplicateId = await _repository
          .findMyOpenDuplicate(
            userId: widget.userId,
            category: category,
            latitude: location.latitude,
            longitude: location.longitude,
            ignoreReportId: widget.editReportId,
          )
          .timeout(const Duration(seconds: 4));
    } on TimeoutException {
      return false;
    } on FirebaseException {
      return false;
    }
    if (duplicateId == null || !mounted) return false;
    final folio = friendlyFolio(duplicateId);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ya reportaste este problema'),
        content: Text(
          'Tienes un reporte abierto de «$category» en este mismo lugar '
          '(folio $folio).\n\n'
          'Puedes seguir su avance en Mis reportes.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
    return true;
  }

  Future<void> _resubmit(
    String category,
    String description,
    LatLng location,
    Uint8List? photo,
  ) async {
    await _repository.resubmitReport(
      reportId: widget.editReportId!,
      category: category,
      description: description,
      latitude: location.latitude,
      longitude: location.longitude,
      newPhoto: photo,
    );
    if (!mounted) return;
    _showMessage('Reporte corregido y enviado de nuevo a revisión.');
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final photo = _photo ?? _currentPhoto;
    final location = _location;

    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Corregir reporte' : 'Nuevo reporte'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              _section(context, 'Fotografía', Icons.photo_camera_outlined, [
                if (photo != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.memory(photo, height: 194, fit: BoxFit.cover),
                  ),
                  const SizedBox(height: 10),
                ],
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _busy
                          ? null
                          : () => _pickPhoto(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: const Text('Cámara'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _busy
                          ? null
                          : () => _pickPhoto(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Galería'),
                    ),
                  ],
                ),
                if (photo != null) ...[
                  const SizedBox(height: 12),
                  _assistantPanel(context),
                ],
              ]),
              _section(
                context,
                'Detalles de la incidencia',
                Icons.description_outlined,
                [
                  StreamBuilder<List<String>>(
                    stream: _categories,
                    builder: (context, snapshot) {
                      final categories = [
                        ...?snapshot.data ??
                            (snapshot.hasError
                                ? defaultReportCategories
                                : null),
                      ];
                      final selected = _category;
                      if (selected != null && !categories.contains(selected)) {
                        categories.add(selected);
                      }
                      return DropdownButtonFormField<String>(
                        key: ValueKey(selected),
                        initialValue: selected,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Categoría',
                          helperText: categories.isEmpty
                              ? 'Cargando categorías…'
                              : null,
                        ),
                        items: [
                          for (final category in categories)
                            DropdownMenuItem(
                              value: category,
                              child: Text(
                                category,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: _busy
                            ? null
                            : (value) => setState(() => _category = value),
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _description,
                    enabled: !_busy,
                    minLines: 3,
                    maxLines: 5,
                    maxLength: 500,
                    decoration: const InputDecoration(labelText: 'Descripción'),
                  ),
                ],
              ),
              _section(
                context,
                'Ubicación de la incidencia',
                Icons.place_outlined,
                [
                  const Text(
                    'Si estás en el lugar, usa tu ubicación. Si estás en otro sitio, elige el punto en el mapa.',
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _useCurrentLocation,
                    icon: const Icon(Icons.my_location),
                    label: Text(
                      _locating
                          ? 'Obteniendo ubicación…'
                          : 'Obtener mi ubicación',
                    ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _chooseLocationOnMap,
                    icon: const Icon(Icons.map_outlined),
                    label: const Text('Seleccionar ubicación'),
                  ),
                  if (location != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.secondaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.check_circle_outline,
                            color: colors.secondary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${_selectedOnMap ? 'Punto seleccionado en el mapa' : 'Ubicación actual del teléfono'}\n'
                              '${location.latitude.toStringAsFixed(6)}, '
                              '${location.longitude.toStringAsFixed(6)}',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
              FilledButton.icon(
                onPressed: _busy ? null : _saveReport,
                icon: const Icon(Icons.send_outlined),
                label: Text(
                  _saving
                      ? 'Guardando…'
                      : _editing
                      ? 'Corregir y reenviar'
                      : 'Enviar reporte',
                ),
              ),
              if (_saving) ...[
                const SizedBox(height: 10),
                const LinearProgressIndicator(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _assistantPanel(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final suggestion = _suggestion;

    if (_analyzing) {
      return const Row(
        children: [
          SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: 10),
          Expanded(child: Text('El asistente está revisando la foto…')),
        ],
      );
    }

    if (suggestion == null) {
      return const Text(
        'Asistente no disponible (sin conexión o sin respuesta). '
        'Llena los datos manualmente.',
        style: TextStyle(color: Colors.black54),
      );
    }

    if (!suggestion.valid) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colors.errorContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _aiFlagged
                  ? 'Enviarás la foto y el personal la revisará.'
                  : 'Esta foto no parece mostrar un problema urbano.',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: colors.onErrorContainer,
              ),
            ),
            if (suggestion.reason.isNotEmpty && !_aiFlagged) ...[
              const SizedBox(height: 4),
              Text(
                suggestion.reason,
                style: TextStyle(color: colors.onErrorContainer),
              ),
            ],
            if (!_aiFlagged) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.tonal(
                    onPressed: _busy ? null : _discardRejectedPhoto,
                    child: const Text('Elegir otra foto'),
                  ),
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => setState(() => _aiFlagged = true),
                    child: const Text('La foto sí muestra el problema'),
                  ),
                ],
              ),
            ],
          ],
        ),
      );
    }

    final priority = incidentPriorities[suggestion.priority];
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome, color: colors.secondary, size: 20),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Sugerencia del asistente',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (suggestion.category != null)
            Text('Categoría: ${suggestion.category}'),
          if (priority != null) Text('Prioridad sugerida: $priority'),
          if (suggestion.description.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              '«${suggestion.description}»',
              style: const TextStyle(fontStyle: FontStyle.italic),
            ),
          ],
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: _suggestionApplied
                ? const Text('Sugerencia aplicada. Puedes editar los datos.')
                : FilledButton.tonalIcon(
                    onPressed: _busy
                        ? null
                        : () => _applySuggestion(suggestion),
                    icon: const Icon(Icons.check),
                    label: const Text('Usar sugerencia'),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _section(
    BuildContext context,
    String title,
    IconData icon,
    List<Widget> children,
  ) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, color: theme.colorScheme.secondary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}
