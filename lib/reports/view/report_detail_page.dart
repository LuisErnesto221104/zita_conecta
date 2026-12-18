import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:zita_conecta/reports/report_folio.dart';
import 'package:zita_conecta/reports/report_history.dart';
import 'package:zita_conecta/reports/report_repository.dart';
import 'package:zita_conecta/reports/report_status_catalog.dart';
import 'package:zita_conecta/reports/view/new_report_page.dart';
import 'package:zita_conecta/reports/view/report_location_map.dart';

/// Detalle de un reporte del ciudadano: foto, ubicación, estado, motivo del
/// rechazo (si lo hubo) e historial. Desde aquí corrige y reenvía.
class ReportDetailPage extends StatefulWidget {
  const ReportDetailPage({
    super.key,
    required this.userId,
    required this.reportId,
    this.onReviewResolution,
  });

  final String userId;
  final String reportId;

  /// Abre la revisión de la reparación cuando el reporte está resuelto.
  final void Function(String reportId, String evidenceId)? onReviewResolution;

  @override
  State<ReportDetailPage> createState() => _ReportDetailPageState();
}

class _ReportDetailPageState extends State<ReportDetailPage> {
  late final _report = FirebaseFirestore.instance
      .collection('reports')
      .doc(widget.reportId)
      .snapshots();
  late final _photo = ReportRepository().getInitialPhoto(widget.reportId);
  late final _statusLabels = ReportStatusCatalog().watchLabels();

  Future<void> _edit(Map<String, dynamic> report) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => NewReportPage(
          userId: widget.userId,
          editReportId: widget.reportId,
          initialReport: report,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Detalle del reporte')),
      body: StreamBuilder(
        stream: _report,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('No se pudo cargar el reporte.'));
          }
          final report = snapshot.data?.data();
          if (report == null) {
            return const Center(child: CircularProgressIndicator());
          }

          final status = report['status'];
          final rejected = status == 'rejected';
          final location = report['location'];
          final evidenceId = report['repairEvidenceId'];
          final history = buildReportHistory(report);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                reportFolio(widget.reportId, report),
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              StreamBuilder(
                stream: _statusLabels,
                builder: (context, labels) => Wrap(
                  spacing: 8,
                  children: [
                    Chip(label: Text('${report['category']}')),
                    Chip(
                      label: Text(reportStatusLabel(status, labels.data)),
                      backgroundColor: rejected
                          ? theme.colorScheme.errorContainer
                          : theme.colorScheme.secondaryContainer,
                    ),
                  ],
                ),
              ),
              if (rejected) ...[
                const SizedBox(height: 8),
                Card(
                  color: theme.colorScheme.errorContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Motivo del rechazo',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          (report['reviewNote'] as String?)
                                      ?.trim()
                                      .isNotEmpty ==
                                  true
                              ? report['reviewNote'] as String
                              : 'El administrador no indicó un motivo.',
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: () => _edit(report),
                          icon: const Icon(Icons.edit_outlined),
                          label: const Text('Corregir y reenviar'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              if (status == 'resolved' &&
                  evidenceId is String &&
                  widget.onReviewResolution != null) ...[
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: () =>
                      widget.onReviewResolution!(widget.reportId, evidenceId),
                  icon: const Icon(Icons.task_alt),
                  label: const Text('Revisar la solución'),
                ),
              ],
              const SizedBox(height: 16),
              Text('Descripción', style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              Text('${report['description']}'),
              const SizedBox(height: 16),
              FutureBuilder(
                future: _photo,
                builder: (context, photo) => switch (photo) {
                  AsyncSnapshot(:final data?) => ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(data, height: 200, fit: BoxFit.cover),
                  ),
                  AsyncSnapshot(hasError: true) => const SizedBox.shrink(),
                  _ => const LinearProgressIndicator(),
                },
              ),
              if (location is GeoPoint) ...[
                const SizedBox(height: 16),
                Text('Ubicación', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                ReportLocationMap(location: location),
              ],
              const SizedBox(height: 16),
              Text('Historial', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              if (history.isEmpty)
                const Text('Pendiente de sincronizar con el servidor.')
              else
                for (final entry in history) _HistoryTile(entry: entry),
            ],
          );
        },
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.entry});

  final ReportHistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final local = entry.at.toLocal();
    String two(int value) => value.toString().padLeft(2, '0');
    final when =
        '${two(local.day)}/${two(local.month)}/${local.year} '
        '${two(local.hour)}:${two(local.minute)}';

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        entry.isProblem ? Icons.error_outline : Icons.check_circle_outline,
        color: entry.isProblem ? colors.error : colors.secondary,
      ),
      title: Text(entry.title),
      subtitle: Text(entry.note == null ? when : '$when\n«${entry.note}»'),
    );
  }
}
