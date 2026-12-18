import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:zita_conecta/reports/incident_repository.dart';
import 'package:zita_conecta/reports/report_repository.dart';
import 'package:zita_conecta/reports/report_status_catalog.dart';
import 'package:zita_conecta/reports/view/incident_staff_page.dart';
import 'package:zita_conecta/reports/report_folio.dart';

typedef _Document = QueryDocumentSnapshot<Map<String, dynamic>>;

class DepartmentInboxPage extends StatefulWidget {
  const DepartmentInboxPage({
    super.key,
    required this.departmentId,
    required this.headId,
    required this.assignmentMode,
  });

  final String? departmentId;
  final String headId;
  final bool assignmentMode;

  @override
  State<DepartmentInboxPage> createState() => _DepartmentInboxPageState();
}

class _DepartmentInboxPageState extends State<DepartmentInboxPage> {
  final _reportsRepository = ReportRepository();
  final _incidentRepository = IncidentRepository();
  late final _reports = _reportsRepository.watchDepartmentInbox(
    widget.departmentId!,
    onlyUnassigned: widget.assignmentMode,
  );
  late final _workers = _reportsRepository.watchDepartmentWorkers(
    widget.departmentId!,
  );
  late final _profiles = _incidentRepository.watchDepartmentProfiles(
    widget.departmentId!,
  );
  late final _markers = _reportsRepository.watchPublicIncidents();
  late final _statusLabels = ReportStatusCatalog().watchLabels();

  bool _saving = false;

  Future<void> _assign(String reportId, List<_Document> workers) async {
    final workerId = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Seleccionar trabajador'),
        children: [
          for (final worker in workers)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, worker.id),
              child: Text(
                (worker.data()['name'] as String? ?? '').trim().isEmpty
                    ? worker.data()['email'].toString()
                    : "${worker.data()['name']} · ${worker.data()['email']}",
              ),
            ),
        ],
      ),
    );
    if (workerId == null || !mounted) return;

    setState(() => _saving = true);
    try {
      await _reportsRepository.assignToWorker(
        reportId: reportId,
        workerId: workerId,
        headId: widget.headId,
      );
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Reporte asignado.')));
      }
    } on FirebaseException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo asignar (${error.code}).')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  int _rank(String? priority) {
    final order = incidentPriorities.keys.toList();
    final index = order.indexOf(priority ?? '');
    return index == -1 ? order.length : index;
  }

  Widget _reportList(
    List<_Document> reports,
    List<_Document> profiles,
    List<_Document> markers, {
    List<_Document>? workers,
  }) {
    final priorities = {
      for (final doc in profiles) doc.id: doc.data()['priority'] as String?,
    };
    final confirmations = {
      for (final doc in markers)
        doc.id: (doc.data()['confirmationCount'] as num?)?.toInt() ?? 0,
    };

    final ordered = reports.toList()
      ..sort((first, second) {
        final byPriority = _rank(
          priorities[first.id],
        ).compareTo(_rank(priorities[second.id]));
        if (byPriority != 0) return byPriority;
        final bySupport = (confirmations[second.id] ?? 0).compareTo(
          confirmations[first.id] ?? 0,
        );
        if (bySupport != 0) return bySupport;
        final firstTime =
            (first.data()['createdAt'] as Timestamp?)?.millisecondsSinceEpoch ??
            0;
        final secondTime =
            (second.data()['createdAt'] as Timestamp?)
                ?.millisecondsSinceEpoch ??
            0;
        final byDate = firstTime.compareTo(secondTime);
        return byDate == 0 ? first.id.compareTo(second.id) : byDate;
      });

    return StreamBuilder(
      stream: _statusLabels,
      builder: (context, snapshot) => ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: ordered.length,
        itemBuilder: (context, index) {
          final report = ordered[index];
          final data = report.data();
          final category = data['category'] as String;
          final priority = incidentPriorities[priorities[report.id]];
          final status = reportStatusLabel(data['status'], snapshot.data);

          return Card(
            child: ListTile(
              title: Text(category),
              subtitle: Text(
                "${friendlyFolioFromStored('${data['folio']}')}\n$status · ${priority ?? 'Sin prioridad'}\n"
                "${confirmations[report.id] ?? 0} apoyos · ${data['description']}",
              ),
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => IncidentStaffPage(
                    incidentId: report.id,
                    category: category,
                  ),
                ),
              ),
              trailing: workers == null
                  ? const Icon(Icons.chevron_right)
                  : TextButton(
                      onPressed: _saving || workers.isEmpty
                          ? null
                          : () => _assign(report.id, workers),
                      child: const Text('Asignar'),
                    ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.assignmentMode ? 'Asignar personal' : 'Reportes recibidos',
      ),
    ),
    body: widget.departmentId == null
        ? const Center(child: Text('Tu cuenta necesita un departamento.'))
        : StreamBuilder(
            stream: _reports,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Center(
                  child: Text('No se pudieron consultar los reportes.'),
                );
              }
              final reports = snapshot.data?.docs;
              if (reports == null) {
                return const Center(child: CircularProgressIndicator());
              }
              if (reports.isEmpty) {
                return Center(
                  child: Text(
                    widget.assignmentMode
                        ? 'No hay reportes pendientes de asignación.'
                        : 'Este departamento todavía no tiene reportes.',
                  ),
                );
              }

              return StreamBuilder(
                stream: _profiles,
                builder: (context, profileSnapshot) => StreamBuilder(
                  stream: _markers,
                  builder: (context, markerSnapshot) {
                    if (profileSnapshot.hasError || markerSnapshot.hasError) {
                      return const Center(
                        child: Text(
                          'No se pudieron consultar las prioridades.',
                        ),
                      );
                    }
                    final profiles = profileSnapshot.data?.docs;
                    final markers = markerSnapshot.data?.docs;
                    if (profiles == null || markers == null) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (!widget.assignmentMode) {
                      return _reportList(reports, profiles, markers);
                    }

                    return StreamBuilder(
                      stream: _workers,
                      builder: (context, workerSnapshot) {
                        if (workerSnapshot.hasError) {
                          return const Center(
                            child: Text('No se pudo consultar al personal.'),
                          );
                        }
                        final workers = workerSnapshot.data?.docs;
                        if (workers == null) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        return Column(
                          children: [
                            if (_saving) const LinearProgressIndicator(),
                            if (workers.isEmpty)
                              const Padding(
                                padding: EdgeInsets.all(12),
                                child: Text(
                                  'Este departamento aún no tiene personal.',
                                ),
                              ),
                            Expanded(
                              child: _reportList(
                                reports,
                                profiles,
                                markers,
                                workers: workers,
                              ),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              );
            },
          ),
  );
}
