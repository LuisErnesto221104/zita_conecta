import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:zita_conecta/admin/admin_repository.dart';
import 'package:zita_conecta/reports/incident_repository.dart';
import 'package:zita_conecta/reports/report_repository.dart';
import 'package:zita_conecta/reports/report_status_catalog.dart';

class IncidentDetailPage extends StatefulWidget {
  const IncidentDetailPage({
    super.key,
    required this.incidentId,
    required this.category,
  });

  final String incidentId;
  final String category;

  @override
  State<IncidentDetailPage> createState() => _IncidentDetailPageState();
}

class _IncidentDetailPageState extends State<IncidentDetailPage> {
  final _repository = IncidentRepository();
  late final _userId = FirebaseAuth.instance.currentUser!.uid;
  late final _profile = _repository.watchProfile(widget.incidentId);
  late final _marker = _repository.watchMarker(widget.incidentId);
  late final _confirmation = _repository.watchConfirmation(
    widget.incidentId,
    _userId,
  );
  late final _departments = AdminRepository().watchDepartments();
  late final _statusLabels = ReportStatusCatalog().watchLabels();
  late final Future<bool> _isMine = ReportRepository()
      .isMyReport(widget.incidentId, _userId)
      .catchError((Object _) => false);
  bool _saving = false;

  Future<void> _confirm() async {
    if (_saving) return;
    setState(() => _saving = true);

    try {
      final added = await ReportRepository().confirmAffected(
        incidentId: widget.incidentId,
        userId: _userId,
      );
      if (!mounted) return;
      _message(added ? 'Apoyo registrado.' : 'Ya confirmaste esta incidencia.');
    } on OwnReportException catch (error) {
      if (mounted) _message(error.toString());
    } catch (_) {
      if (mounted) _message('No se pudo registrar el apoyo.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openReportUpdate() async {
    final sent = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            _IncidentUpdateForm(incidentId: widget.incidentId, userId: _userId),
      ),
    );
    if (mounted && sent == true) {
      _message('El responsable revisará tu aportación.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Incidencia')),
      body: StreamBuilder(
        stream: _profile,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('No se pudo cargar la ficha.'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final profile = snapshot.data!.data();
          final status = profile?['status'];
          final priority = incidentPriorities[profile?['priority']];
          final updatedAt = profile?['updatedAt'];
          final date = updatedAt is Timestamp
              ? MaterialLocalizations.of(
                  context,
                ).formatShortDate(updatedAt.toDate().toLocal())
              : null;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.category,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          if (status != null)
                            StreamBuilder(
                              stream: _statusLabels,
                              builder: (context, snapshot) => Chip(
                                label: Text(
                                  reportStatusLabel(status, snapshot.data),
                                ),
                              ),
                            ),
                          if (priority != null)
                            Chip(label: Text('Prioridad $priority')),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        profile?['summary'] as String? ??
                            'La descripción pública está pendiente de publicación.',
                      ),
                      if (profile != null) ...[
                        const SizedBox(height: 16),
                        StreamBuilder<List<Department>>(
                          stream: _departments,
                          builder: (context, departmentsSnapshot) {
                            final list = departmentsSnapshot.data;
                            if (list == null) return const SizedBox.shrink();
                            for (final dept in list) {
                              if (dept.id == profile['departmentId']) {
                                return Text('Área responsable: ${dept.name}');
                              }
                            }
                            return const SizedBox.shrink();
                          },
                        ),
                        if (date != null) Text('Última actualización: $date'),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              StreamBuilder(
                stream: _marker,
                builder: (context, markerSnapshot) {
                  if (markerSnapshot.hasError) {
                    return const Text('No se pudo consultar el apoyo.');
                  }
                  if (!markerSnapshot.hasData) {
                    return const LinearProgressIndicator();
                  }
                  final marker = markerSnapshot.data?.data();
                  final count =
                      (marker?['confirmationCount'] as num?)?.toInt() ?? 0;
                  final open = marker?['isOpen'] == true && status != 'closed';
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        count == 1
                            ? '1 persona confirmó que le afecta'
                            : '$count personas confirmaron que les afecta',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 10),
                      FutureBuilder<bool>(
                        future: _isMine,
                        builder: (context, mine) => mine.data == true
                            ? const Card(
                                child: ListTile(
                                  leading: Icon(Icons.person_pin_circle),
                                  title: Text('Este es tu reporte'),
                                  subtitle: Text(
                                    'Los apoyos son para otros vecinos '
                                    'afectados por el mismo problema.',
                                  ),
                                ),
                              )
                            : StreamBuilder(
                                stream: _confirmation,
                                builder: (context, support) {
                                  final confirmed =
                                      support.data?.exists == true;
                                  if (!open && !confirmed)
                                    return const SizedBox.shrink();

                                  return FilledButton.icon(
                                    onPressed:
                                        open &&
                                            !confirmed &&
                                            support.hasData &&
                                            !_saving
                                        ? _confirm
                                        : null,
                                    icon: Icon(
                                      confirmed ? Icons.check : Icons.add,
                                    ),
                                    label: Text(
                                      confirmed
                                          ? 'Ya confirmaste'
                                          : 'También me afecta',
                                    ),
                                  );
                                },
                              ),
                      ),
                      if (open && profile != null) ...[
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: _openReportUpdate,
                          icon: const Icon(Icons.add_a_photo_outlined),
                          label: const Text('La incidencia empeoró'),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _IncidentUpdateForm extends StatefulWidget {
  const _IncidentUpdateForm({required this.incidentId, required this.userId});

  final String incidentId;
  final String userId;

  @override
  State<_IncidentUpdateForm> createState() => _IncidentUpdateFormState();
}

class _IncidentUpdateFormState extends State<_IncidentUpdateForm> {
  final _note = TextEditingController();
  final _picker = ImagePicker();
  final _repository = IncidentRepository();
  Uint8List? _photo;
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _message(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pick(ImageSource source) async {
    if (_busy) return;
    setState(() => _busy = true);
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
      if (bytes.isEmpty || bytes.length > 307200) {
        _message('Selecciona una foto válida de hasta 300 KB.');
        return;
      }
      setState(() => _photo = bytes);
    } catch (_) {
      if (mounted) _message('No se pudo cargar la foto.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _send() async {
    if (_busy) return;
    final note = _note.text.trim();
    final photo = _photo;

    if (note.length < 10 || photo == null) {
      _message(
        'Agrega una foto y describe el cambio en al menos 10 caracteres.',
      );
      return;
    }

    setState(() => _busy = true);
    try {
      await _repository.sendUpdate(
        id: widget.incidentId,
        userId: widget.userId,
        note: note,
        photo: photo,
      );
      if (mounted) Navigator.pop(context, true);
    } on StateError catch (error) {
      if (mounted) _message(error.message);
    } catch (_) {
      if (mounted)
        _message('No se pudo enviar la aportación. Revisa tu conexión.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final photo = _photo;
    return Scaffold(
      appBar: AppBar(title: const Text('La incidencia empeoró')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _note,
            enabled: !_busy,
            maxLines: 3,
            maxLength: 300,
            decoration: const InputDecoration(labelText: 'Describe qué cambió'),
          ),
          if (photo != null)
            Image.memory(photo, height: 190, fit: BoxFit.contain),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _pick(ImageSource.camera),
                icon: const Icon(Icons.camera_alt_outlined),
                label: const Text('Cámara'),
              ),
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _pick(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Galería'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _busy ? null : _send,
            child: Text(_busy ? 'Procesando…' : 'Enviar al responsable'),
          ),
        ],
      ),
    );
  }
}
