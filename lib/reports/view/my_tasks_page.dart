import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:zita_conecta/reports/report_repository.dart';
import 'package:image_picker/image_picker.dart';
import 'package:zita_conecta/reports/report_folio.dart';

class MyTasksPage extends StatefulWidget {
  const MyTasksPage({
    super.key,
    required this.workerId,
    required this.departmentId,
  });

  final String workerId;
  final String? departmentId;

  @override
  State<MyTasksPage> createState() => _MyTasksPageState();
}

class _MyTasksPageState extends State<MyTasksPage> {
  final _repository = ReportRepository();
  late final _tasks = _repository.watchAssignedTasks(
    workerId: widget.workerId,
    departmentId: widget.departmentId!,
  );
  bool _saving = false;

  Future<void> _startTask(String reportId) async {
    if (_saving) return;

    setState(() => _saving = true);
    try {
      await _repository.startTask(
        reportId: reportId,
        workerId: widget.workerId,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Atención iniciada')));
    } on FirebaseException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo iniciar la atención (${error.code})'),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _sendEvidence(String reportId) async {
    if (_saving) return;
    setState(() => _saving = true);

    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.camera,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 50,
      );
      if (file == null || !mounted) return;

      final photo = await file.readAsBytes();
      if (!mounted) return;

      if (photo.isEmpty || photo.length > 307200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('La foto debe pesar hasta 300 KB.')),
        );
        return;
      }

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Evidencia de reparación'),
          content: Image.memory(photo, height: 200, fit: BoxFit.contain),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Enviar a revisión'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;

      await _repository.submitRepairEvidence(reportId, photo);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Evidencia enviada a revisión.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo enviar la evidencia.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mis tareas')),
      body: widget.departmentId == null
          ? const Center(child: Text('Tu cuenta necesita un departamento.'))
          : StreamBuilder(
              stream: _tasks,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('No se pudieron consultar tus tareas.'),
                  );
                }

                final tasks = snapshot.data?.docs;
                if (tasks == null) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (tasks.isEmpty) {
                  return const Center(
                    child: Text('Aún no tienes tareas asignadas.'),
                  );
                }

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (_saving) const LinearProgressIndicator(),
                    for (final task in tasks) _taskCard(task),
                  ],
                );
              },
            ),
    );
  }

  Widget _taskCard(QueryDocumentSnapshot<Map<String, dynamic>> task) {
    final data = task.data();
    final location = data['location'] as GeoPoint;
    final status = data['status'] as String;
    final citizenReviewedAt = data['citizenReviewedAt'] as Timestamp?;
    final repairReviewedAt = data['repairReviewedAt'] as Timestamp?;
    final citizenReviewIsLatest =
        citizenReviewedAt != null &&
        (repairReviewedAt == null ||
            citizenReviewedAt.compareTo(repairReviewedAt) > 0);

    final reviewNote =
        (data[citizenReviewIsLatest ? 'citizenReviewNote' : 'repairReviewNote']
            as String?) ??
        '';
    final label = switch (status) {
      'assigned' => 'Asignado',
      'inProgress' => 'En atención',
      'pendingReview' => 'Pendiente de revisión',
      'resolved' => 'Resuelto',
      _ => status,
    };

    return Card(
      child: ExpansionTile(
        title: Text(data['category'] as String),
        subtitle: Text(
          '${friendlyFolioFromStored('${data['folio']}')}\n$label',
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(data['description'] as String),
          const SizedBox(height: 8),
          Text(
            'Ubicación: ${location.latitude.toStringAsFixed(6)}, '
            '${location.longitude.toStringAsFixed(6)}',
          ),
          if (status == 'assigned')
            TextButton(
              onPressed: _saving ? null : () => _startTask(task.id),
              child: const Text('Iniciar atención'),
            ),
          if (status == 'inProgress') ...[
            if (reviewNote.isNotEmpty) Text('Observaciones: $reviewNote'),
            TextButton.icon(
              onPressed: _saving ? null : () => _sendEvidence(task.id),
              icon: const Icon(Icons.camera_alt_outlined),
              label: const Text('Subir evidencia'),
            ),
          ],
        ],
      ),
    );
  }
}
