import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:zita_conecta/reports/incident_repository.dart';
import 'package:zita_conecta/reports/report_repository.dart';
import 'package:zita_conecta/reports/view/report_comments_page.dart';
import 'package:zita_conecta/reports/report_folio.dart';

class PublishedIncidentsPage extends StatefulWidget {
  const PublishedIncidentsPage({super.key});

  @override
  State<PublishedIncidentsPage> createState() => _PublishedIncidentsPageState();
}

class _PublishedIncidentsPageState extends State<PublishedIncidentsPage> {
  late final _reports = ReportRepository().watchPublicIncidents();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Incidencias publicadas')),
    body: StreamBuilder(
      stream: _reports,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text('No se pudieron consultar las incidencias.'),
          );
        }
        final reports = snapshot.data?.docs;
        if (reports == null) {
          return const Center(child: CircularProgressIndicator());
        }
        if (reports.isEmpty) {
          return const Center(child: Text('No hay incidencias publicadas.'));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: reports.length,
          itemBuilder: (context, index) {
            final report = reports[index];
            final category = report.data()['category'] as String;
            return Card(
              child: ListTile(
                title: Text(category),
                subtitle: Text(reportFolio(report.id, report.data())),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => IncidentStaffPage(
                      incidentId: report.id,
                      category: category,
                      canPublish: true,
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    ),
  );
}

class IncidentStaffPage extends StatefulWidget {
  const IncidentStaffPage({
    super.key,
    required this.incidentId,
    required this.category,
    this.canPublish = false,
  });

  final String incidentId;
  final String category;
  final bool canPublish;

  @override
  State<IncidentStaffPage> createState() => _IncidentStaffPageState();
}

class _IncidentStaffPageState extends State<IncidentStaffPage> {
  final _repository = IncidentRepository();
  late final _profile = _repository.watchProfile(widget.incidentId);
  late final _updates = _repository.watchUpdates(widget.incidentId);
  late final _priorityReview = _repository.watchPriorityReview(
    widget.incidentId,
  );
  bool _saving = false;

  void _message(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _save(Future<void> Function() action, String message) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await action();
      if (mounted) _message(message);
    } on StateError catch (error) {
      if (mounted) _message(error.message);
    } on FirebaseException catch (error) {
      if (mounted) _message('No se pudo guardar (${error.code}).');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _edit(
    Map<String, dynamic>? profile, {
    required bool summary,
  }) async {
    final result = await showDialog<({String text, String priority})>(
      context: context,
      builder: (_) =>
          _IncidentEditDialog(editSummary: summary, profile: profile),
    );
    if (!mounted || result == null) return;

    if (summary) {
      await _save(
        () => _repository.publishProfile(
          id: widget.incidentId,
          summary: result.text,
          priority: result.priority,
        ),
        'Ficha pública guardada.',
      );
    } else {
      await _save(
        () => _repository.changePriority(
          id: widget.incidentId,
          priority: result.priority,
          reason: result.text,
        ),
        'Prioridad actualizada.',
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.category),
      actions: [
        IconButton(
          tooltip: 'Comentarios del reporte',
          icon: const Icon(Icons.forum_outlined),
          onPressed: () => ReportCommentsPage.open(context, widget.incidentId),
        ),
      ],
    ),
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

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(friendlyFolio(widget.incidentId)),
            const SizedBox(height: 12),
            if (profile != null) ...[
              Text(profile['summary'] as String),
              if (incidentPriorities[profile['priority']] case final priority?)
                Text('Prioridad: $priority'),
              StreamBuilder(
                stream: _priorityReview,
                builder: (context, review) {
                  final note = review.data?.data()?['note'] as String?;
                  return note == null
                      ? const SizedBox.shrink()
                      : Text('Motivo interno: $note');
                },
              ),
              if (profile['status'] != 'closed')
                OutlinedButton(
                  onPressed: _saving
                      ? null
                      : () => _edit(profile, summary: false),
                  child: const Text('Cambiar prioridad'),
                ),
            ] else
              const Text(
                'Todavía falta publicar la descripción y la prioridad.',
              ),
            if (widget.canPublish)
              OutlinedButton(
                onPressed: _saving ? null : () => _edit(profile, summary: true),
                child: Text(
                  profile == null
                      ? 'Publicar ficha'
                      : 'Editar descripción pública',
                ),
              ),
            const SizedBox(height: 18),
            Text(
              'Aportaciones ciudadanas',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            StreamBuilder(
              stream: _updates,
              builder: (context, updateSnapshot) {
                if (updateSnapshot.hasError) {
                  return const Text(
                    'No se pudieron consultar las aportaciones.',
                  );
                }
                final documents = updateSnapshot.data?.docs;
                if (documents == null) return const LinearProgressIndicator();
                if (documents.isEmpty) {
                  return const Text('Aún no hay aportaciones.');
                }
                return Column(
                  children: [
                    for (final document in documents)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(document.data()['note'] as String),
                              if (document.data()['photo']
                                  case final Blob photo)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  child: Image.memory(
                                    photo.bytes,
                                    height: 180,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              if (document.data()['status'] == 'pending')
                                TextButton(
                                  onPressed: _saving
                                      ? null
                                      : () => _save(
                                          () => _repository.markUpdateReviewed(
                                            widget.incidentId,
                                            document.id,
                                          ),
                                          'Aportación revisada.',
                                        ),
                                  child: const Text('Marcar como revisada'),
                                )
                              else
                                const Text('Revisada'),
                            ],
                          ),
                        ),
                      ),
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

class _IncidentEditDialog extends StatefulWidget {
  const _IncidentEditDialog({required this.editSummary, this.profile});

  final bool editSummary;
  final Map<String, dynamic>? profile;

  @override
  State<_IncidentEditDialog> createState() => _IncidentEditDialogState();
}

class _IncidentEditDialogState extends State<_IncidentEditDialog> {
  late final _text = TextEditingController(
    text: widget.editSummary
        ? (widget.profile?['summary'] as String? ?? '')
        : '',
  );
  late String _priority = widget.profile?['priority'] as String? ?? 'medium';

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final valid = _text.text.trim().length >= (widget.editSummary ? 10 : 1);
    return AlertDialog(
      scrollable: true,
      title: Text(widget.editSummary ? 'Ficha pública' : 'Cambiar prioridad'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!widget.editSummary || widget.profile == null)
            DropdownButtonFormField<String>(
              initialValue: _priority,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Prioridad'),
              items: [
                for (final priority in incidentPriorities.entries)
                  DropdownMenuItem(
                    value: priority.key,
                    child: Text(priority.value),
                  ),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _priority = value);
              },
            ),
          const SizedBox(height: 10),
          TextField(
            controller: _text,
            maxLines: 3,
            maxLength: widget.editSummary ? 400 : 300,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: widget.editSummary
                  ? 'Descripción pública'
                  : 'Motivo del cambio',
              helperText: widget.editSummary
                  ? 'Evita nombres, domicilios y datos personales.'
                  : null,
              helperMaxLines: 2,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: valid
              ? () => Navigator.pop(context, (
                  text: _text.text.trim(),
                  priority: _priority,
                ))
              : null,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
