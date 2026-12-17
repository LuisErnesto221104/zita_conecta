import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:zita_conecta/admin/admin_repository.dart';
import 'package:zita_conecta/admin/report_statistics.dart';
import 'package:zita_conecta/reports/report_repository.dart';
import 'package:zita_conecta/reports/report_status_catalog.dart';

class AdminStatisticsPage extends StatefulWidget {
  const AdminStatisticsPage({super.key});

  @override
  State<AdminStatisticsPage> createState() => _AdminStatisticsPageState();
}

class _AdminStatisticsPageState extends State<AdminStatisticsPage> {
  late final _reports = ReportRepository().watchAllReports();
  late final _departments = AdminRepository().watchDepartments();
  late final _statusLabels = ReportStatusCatalog().watchLabels();

  DateTimeRange? _range;
  bool _exporting = false;

  String _formatDate(DateTime date) =>
      MaterialLocalizations.of(context).formatShortDate(date);

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year, now.month, now.day),
      initialDateRange: _range,
      helpText: 'Periodo de los reportes',
      saveText: 'Aplicar',
    );
    if (range != null && mounted) setState(() => _range = range);
  }

  Future<void> _exportCsv(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
    Map<String, String> departments,
    Map<String, dynamic> labels,
  ) async {
    setState(() => _exporting = true);
    try {
      final csv = reportsToCsv(
        [
          for (final document in documents)
            (id: document.id, data: document.data()),
        ],
        departments: departments,
        statusLabels: labels,
      );
      final now = DateTime.now();
      final name =
          'reportes_zitaconecta_${now.year}${now.month.toString().padLeft(2, '0')}'
          '${now.day.toString().padLeft(2, '0')}.csv';
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(utf8.encode(csv), name: name, mimeType: 'text/csv'),
          ],
          fileNameOverrides: [name],
          subject: 'Reportes ZitaConecta',
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo exportar el CSV.')),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Map<String, dynamic>>(
      stream: _statusLabels,
      builder: (context, labelsSnapshot) {
        final labels = labelsSnapshot.data ?? const <String, dynamic>{};
        return StreamBuilder(
          stream: _departments,
          builder: (context, departmentsSnapshot) {
            final names = {
              for (final department
                  in departmentsSnapshot.data ?? const <Department>[])
                department.id: department.name,
            };
            return StreamBuilder(
              stream: _reports,
              builder: (context, reportsSnapshot) =>
                  _body(context, reportsSnapshot, names, labels),
            );
          },
        );
      },
    );
  }

  Widget _body(
    BuildContext context,
    AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> snapshot,
    Map<String, String> departments,
    Map<String, dynamic> labels,
  ) {
    final allDocuments = snapshot.data?.docs;
    final range = _range;
    final documents = allDocuments == null
        ? null
        : [
            for (final document in allDocuments)
              if (filterByDate(
                [document.data()],
                from: range?.start,
                to: range?.end,
              ).isNotEmpty)
                document,
          ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Estadísticas'),
        actions: [
          IconButton(
            tooltip: 'Exportar CSV',
            icon: const Icon(Icons.download_outlined),
            onPressed: documents == null || documents.isEmpty || _exporting
                ? null
                : () => _exportCsv(documents, departments, labels),
          ),
        ],
      ),
      body: Builder(
        builder: (context) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('No se pudieron cargar las estadísticas.'),
            );
          }
          if (documents == null) {
            return const Center(child: CircularProgressIndicator());
          }

          final reports = [for (final document in documents) document.data()];
          final open = reports
              .where((report) => !finishedStatuses.contains(report['status']))
              .length;
          final closed = reports
              .where((report) => report['status'] == 'closed')
              .length;
          final average = averageDaysToClose(reports);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: ListTile(
                  leading: const Icon(Icons.date_range_outlined),
                  title: Text(
                    range == null
                        ? 'Todo el periodo'
                        : '${_formatDate(range.start)} – ${_formatDate(range.end)}',
                  ),
                  subtitle: const Text('Toca para filtrar por fechas'),
                  trailing: range == null
                      ? const Icon(Icons.chevron_right)
                      : IconButton(
                          tooltip: 'Quitar filtro',
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() => _range = null),
                        ),
                  onTap: _pickRange,
                ),
              ),
              if (_exporting) const LinearProgressIndicator(),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _StatTile(label: 'Reportes', value: '${reports.length}'),
                  _StatTile(label: 'Abiertos', value: '$open'),
                  _StatTile(label: 'Cerrados', value: '$closed'),
                  _StatTile(
                    label: 'Días promedio al cierre',
                    value: average == null ? '—' : average.toStringAsFixed(1),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (reports.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(
                    child: Text('No hay reportes en este periodo.'),
                  ),
                )
              else ...[
                _BarChartCard(
                  title: 'Por estado',
                  counts: countBy(
                    reports,
                    (report) => reportStatusLabel(report['status'], labels),
                  ),
                ),
                _BarChartCard(
                  title: 'Por categoría',
                  counts: countBy(
                    reports,
                    (report) =>
                        (report['category'] as String?) ?? 'Sin categoría',
                  ),
                ),
                _BarChartCard(
                  title: 'Por departamento',
                  counts: countBy(reports, (report) {
                    final id = report['departmentId'] as String?;
                    if (id == null) return 'Sin canalizar';
                    return departments[id] ?? 'Departamento sin registro';
                  }),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SizedBox(
      width: 150,
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: text.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 2),
              Text(label, style: text.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

/// Gráfica de barras horizontales, ordenada de mayor a menor.
class _BarChartCard extends StatelessWidget {
  const _BarChartCard({required this.title, required this.counts});

  final String title;
  final Map<String, int> counts;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final entries = counts.entries.toList()
      ..sort((first, second) => second.value.compareTo(first.value));
    final maximum = entries.isEmpty ? 1 : entries.first.value;

    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            for (final entry in entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Semantics(
                  label: '${entry.key}: ${entry.value}',
                  excludeSemantics: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              entry.key,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            '${entry.value}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: entry.value / maximum,
                          minHeight: 10,
                          color: colors.secondary,
                          backgroundColor: colors.secondary.withValues(
                            alpha: 0.12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
