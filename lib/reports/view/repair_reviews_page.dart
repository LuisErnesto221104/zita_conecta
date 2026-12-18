import 'package:flutter/material.dart';
import 'package:zita_conecta/reports/report_repository.dart';
import 'package:zita_conecta/reports/report_folio.dart';

class RepairReviewsPage extends StatefulWidget {
  const RepairReviewsPage({
    super.key,
    required this.departmentId,
    required this.headId,
  });

  final String departmentId;
  final String headId;

  @override
  State<RepairReviewsPage> createState() => _RepairReviewsPageState();
}

class _RepairReviewsPageState extends State<RepairReviewsPage> {
  final _repository = ReportRepository();
  late final _reports = _repository.watchRepairReviews(widget.departmentId);
  bool _saving = false;

  Future<void> _review(String reportId, String evidenceId) async {
    var note = '';
    final photo = _repository.getRepairPhoto(reportId, evidenceId);

    final approved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Verificar reparación'),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FutureBuilder(
                future: photo,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Text('No se pudo cargar la foto.');
                  }
                  final bytes = snapshot.data;
                  if (bytes == null) return const LinearProgressIndicator();
                  return Image.memory(bytes, height: 180, fit: BoxFit.contain);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                maxLength: 300,
                maxLines: 2,
                onChanged: (value) => setDialogState(() => note = value),
                decoration: const InputDecoration(
                  labelText: 'Observaciones o motivo de devolución',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: note.trim().isEmpty
                  ? null
                  : () => Navigator.pop(dialogContext, false),
              child: const Text('Devolver'),
            ),
            FutureBuilder(
              future: photo,
              builder: (context, snapshot) => FilledButton(
                onPressed: snapshot.hasData
                    ? () => Navigator.pop(dialogContext, true)
                    : null,
                child: const Text('Aprobar'),
              ),
            ),
          ],
        ),
      ),
    );

    if (approved == null || !mounted) return;
    setState(() => _saving = true);

    try {
      await _repository.reviewRepair(
        reportId: reportId,
        headId: widget.headId,
        approved: approved,
        note: note,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(approved ? 'Reporte resuelto.' : 'Reporte devuelto.'),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo guardar la revisión.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verificar reparaciones')),
      body: StreamBuilder(
        stream: _reports,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('No se pudieron cargar los reportes.'),
            );
          }
          final reports = snapshot.data?.docs;
          if (reports == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (reports.isEmpty) {
            return const Center(
              child: Text('No hay reparaciones por revisar.'),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final report in reports)
                ListTile(
                  title: Text(report.data()['category'] as String),
                  subtitle: Text(
                    friendlyFolioFromStored(report.data()['folio'] as String),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _saving
                      ? null
                      : () => _review(
                          report.id,
                          report.data()['repairEvidenceId'] as String,
                        ),
                ),
            ],
          );
        },
      ),
    );
  }
}
