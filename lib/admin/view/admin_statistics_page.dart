import 'package:flutter/material.dart';
import 'package:zita_conecta/admin/admin_repository.dart';
import 'package:zita_conecta/reports/report_repository.dart';

class AdminStatisticsPage extends StatefulWidget {
  const AdminStatisticsPage({super.key});

  @override
  State<AdminStatisticsPage> createState() => _AdminStatisticsPageState();
}

class _AdminStatisticsPageState extends State<AdminStatisticsPage> {
  late final _reports = ReportRepository().watchAllReports();
  late final _departments = AdminRepository().watchDepartments();

  String _statusLabel(Object? status) => switch (status) {
    'received' => 'Recibido',
    'channeled' => 'Canalizado',
    'rejected' => 'Rechazado',
    'assigned' => 'Asignado',
    'inProgress' => 'En atención',
    'pendingReview' => 'Pendiente de revisión',
    'resolved' => 'Resuelto',
    'closed' => 'Cerrado',
    _ => 'Sin estado',
  };

  Map<String, int> _countBy(
    Iterable<Map<String, dynamic>> reports,
    String Function(Map<String, dynamic>) label,
  ) {
    final counts = <String, int>{};

    for (final report in reports) {
      final key = label(report);
      counts.update(key, (count) => count + 1, ifAbsent: () => 1);
    }

    return counts;
  }

  Widget _section(String title, Map<String, int> counts) {
    final entries = counts.entries.toList()
      ..sort((first, second) => second.value.compareTo(first.value));

    return Card(
      child: Column(
        children: [
          ListTile(title: Text(title)),
          for (final entry in entries)
            ListTile(
              dense: true,
              title: Text(entry.key),
              trailing: Text('${entry.value}'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Estadísticas')),
      body: StreamBuilder(
        stream: _reports,
        builder: (context, reportsSnapshot) {
          if (reportsSnapshot.hasError) {
            return const Center(
              child: Text('No se pudieron cargar las estadísticas.'),
            );
          }

          final documents = reportsSnapshot.data?.docs;
          if (documents == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (documents.isEmpty) {
            return const Center(child: Text('Todavía no hay reportes.'));
          }

          final reports = documents.map((document) => document.data());

          return StreamBuilder(
            stream: _departments,
            builder: (context, departmentsSnapshot) {
              if (departmentsSnapshot.hasError) {
                return const Center(
                  child: Text('No se pudieron cargar los departamentos.'),
                );
              }

              final departments = departmentsSnapshot.data;
              if (departments == null) {
                return const Center(child: CircularProgressIndicator());
              }

              final names = {
                for (final department in departments)
                  department.id: department.name,
              };

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.analytics_outlined),
                      title: const Text('Total de reportes'),
                      trailing: Text('${documents.length}'),
                    ),
                  ),
                  _section(
                    'Por estado',
                    _countBy(
                      reports,
                      (report) => _statusLabel(report['status']),
                    ),
                  ),
                  _section(
                    'Por categoría',
                    _countBy(
                      reports,
                      (report) =>
                          (report['category'] as String?) ?? 'Sin categoría',
                    ),
                  ),
                  _section(
                    'Por departamento',
                    _countBy(reports, (report) {
                      final id = report['departmentId'] as String?;
                      if (id == null) return 'Sin canalizar';
                      return names[id] ?? 'Departamento sin registro';
                    }),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
