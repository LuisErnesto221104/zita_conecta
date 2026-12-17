import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:zita_conecta/admin/admin_repository.dart';
import 'package:zita_conecta/reports/incident_repository.dart';
import 'package:zita_conecta/reports/report_repository.dart';
import 'package:zita_conecta/reports/view/incident_staff_page.dart';

class AdminReportsPage extends StatefulWidget {
  const AdminReportsPage({super.key, required this.adminId});

  final String adminId;

  @override
  State<AdminReportsPage> createState() => _AdminReportsPageState();
}

class _AdminReportsPageState extends State<AdminReportsPage> {
  final repository = ReportRepository();

  late final Stream<QuerySnapshot<Map<String, dynamic>>> reports;

  @override
  void initState() {
    super.initState();
    reports = repository.watchPendingReports();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Validar reportes'),
        actions: [
          IconButton(
            tooltip: 'Incidencias publicadas',
            icon: const Icon(Icons.public),
            onPressed: () {
              Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => const PublishedIncidentsPage(),
                ),
              );
            },
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: reports,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Error al consultar reportes'));
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final documents = snapshot.data!.docs;

          if (documents.isEmpty) {
            return const Center(child: Text('No hay reportes pendientes'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: documents.length,
            itemBuilder: (context, index) {
              final document = documents[index];
              final report = document.data();

              return Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.assignment_late,
                    color: Color(0xFF0D9488),
                  ),
                  title: Text(report['category'] as String),
                  subtitle: Text(
                    report['description'] as String,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => ReviewReportPage(
                          reportId: document.id,
                          adminId: widget.adminId,
                          report: report,
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class ReviewReportPage extends StatefulWidget {
  const ReviewReportPage({
    super.key,
    required this.reportId,
    required this.adminId,
    required this.report,
  });

  final String reportId;
  final String adminId;
  final Map<String, dynamic> report;

  @override
  State<ReviewReportPage> createState() => _ReviewReportPageState();
}

class _ReviewReportPageState extends State<ReviewReportPage> {
  final reportRepository = ReportRepository();
  final adminRepository = AdminRepository();

  final noteController = TextEditingController();
  final _publicSummaryController = TextEditingController();

  late final Future<Uint8List> photo;
  late final Stream<List<Department>> departments;

  String? selectedDepartment;
  String _priority = 'medium';
  bool saving = false;

  @override
  void initState() {
    super.initState();
    photo = reportRepository.getInitialPhoto(widget.reportId);
    final suggested = widget.report['suggestedPriority'];
    if (suggested is String && incidentPriorities.containsKey(suggested)) {
      _priority = suggested;
    }
    departments = adminRepository.watchDepartments();
  }

  @override
  void dispose() {
    noteController.dispose();
    _publicSummaryController.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> review({required bool reject}) async {
    if (saving) return;

    final summary = _publicSummaryController.text.trim();

    if (!reject && selectedDepartment == null) {
      showMessage('Selecciona un departamento');
      return;
    }

    if (!reject && summary.length < 10) {
      showMessage('Escribe una descripción pública de al menos 10 caracteres');
      return;
    }

    if (reject && noteController.text.trim().isEmpty) {
      showMessage('Escribe el motivo del rechazo');
      return;
    }

    setState(() {
      saving = true;
    });

    try {
      await reportRepository.reviewReport(
        reportId: widget.reportId,
        reviewerId: widget.adminId,
        departmentId: reject ? null : selectedDepartment,
        note: noteController.text,
        publicSummary: reject ? null : summary,
        priority: _priority,
      );

      if (!mounted) return;

      showMessage(
        reject ? 'Reporte rechazado' : 'Reporte canalizado correctamente',
      );
      Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        showMessage('No se pudo actualizar el reporte');
      }
    } finally {
      if (mounted) {
        setState(() {
          saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final location = widget.report['location'] as GeoPoint;

    return Scaffold(
      appBar: AppBar(title: const Text('Revisar reporte')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          FutureBuilder<Uint8List>(
            future: photo,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Text('No se pudo cargar la fotografía');
              }

              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              return ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  snapshot.data!,
                  height: 220,
                  fit: BoxFit.cover,
                ),
              );
            },
          ),
          const SizedBox(height: 20),
          Text(
            widget.report['category'] as String,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          Text(widget.report['folio'] as String),
          const SizedBox(height: 12),
          Text(widget.report['description'] as String),
          if (widget.report['aiFlagged'] == true ||
              widget.report['suggestedPriority'] is String) ...[
            const SizedBox(height: 12),
            _AiReviewNote(report: widget.report),
          ],
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.location_on),
              title: const Text('Ubicación del reporte'),
              subtitle: Text(
                '${location.latitude.toStringAsFixed(6)}, '
                '${location.longitude.toStringAsFixed(6)}',
              ),
            ),
          ),
          const SizedBox(height: 20),
          StreamBuilder<List<Department>>(
            stream: departments,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Text('Error al consultar departamentos');
              }

              if (!snapshot.hasData) {
                return const LinearProgressIndicator();
              }

              return DropdownButtonFormField<String>(
                initialValue: selectedDepartment,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Departamento responsable',
                ),
                items: snapshot.data!.map((department) {
                  return DropdownMenuItem<String>(
                    value: department.id,
                    child: Text(
                      department.name,
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: saving
                    ? null
                    : (value) {
                        setState(() {
                          selectedDepartment = value;
                        });
                      },
              );
            },
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _publicSummaryController,
            enabled: !saving,
            maxLines: 3,
            maxLength: 400,
            decoration: const InputDecoration(
              labelText: 'Descripción pública',
              helperText: 'Se muestra en el mapa. Evita datos personales.',
              helperMaxLines: 2,
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _priority,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Prioridad'),
            items: [
              for (final priority in incidentPriorities.entries)
                DropdownMenuItem<String>(
                  value: priority.key,
                  child: Text(priority.value),
                ),
            ],
            onChanged: saving
                ? null
                : (value) {
                    if (value == null) return;
                    setState(() {
                      _priority = value;
                    });
                  },
          ),
          const SizedBox(height: 20),
          TextField(
            controller: noteController,
            enabled: !saving,
            maxLines: 3,
            maxLength: 300,
            decoration: const InputDecoration(
              labelText: 'Observaciones de la revisión',
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: saving ? null : () => review(reject: false),
            icon: const Icon(Icons.check_circle),
            label: Text(saving ? 'Guardando...' : 'Canalizar reporte'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: saving ? null : () => review(reject: true),
            icon: const Icon(Icons.cancel_outlined, color: Colors.red),
            label: const Text(
              'Rechazar reporte',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}

/// Aviso del asistente con IA para quien valida el reporte.
class _AiReviewNote extends StatelessWidget {
  const _AiReviewNote({required this.report});

  final Map<String, dynamic> report;

  @override
  Widget build(BuildContext context) {
    final flagged = report['aiFlagged'] == true;
    final priority = incidentPriorities[report['suggestedPriority']];
    final colors = Theme.of(context).colorScheme;

    return Card(
      color: flagged ? colors.errorContainer : const Color(0xFFE5F5F1),
      child: ListTile(
        leading: Icon(
          flagged ? Icons.report_gmailerrorred_outlined : Icons.auto_awesome,
          color: flagged ? colors.onErrorContainer : colors.secondary,
        ),
        title: Text(
          flagged
              ? 'El asistente con IA marcó esta foto para revisión'
              : 'Sugerencia del asistente con IA',
        ),
        subtitle: Text(
          [
            if (flagged)
              'La IA consideró que la foto no muestra un problema urbano o es '
                  'inapropiada, pero el ciudadano decidió enviarla.',
            if (priority != null) 'Prioridad sugerida: $priority.',
            'Tú decides la prioridad final.',
          ].join(' '),
        ),
      ),
    );
  }
}
