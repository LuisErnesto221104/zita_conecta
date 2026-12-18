import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:zita_conecta/reports/report_repository.dart';
import 'package:zita_conecta/reports/report_folio.dart';

class ReportNotificationsPage extends StatefulWidget {
  const ReportNotificationsPage({super.key, required this.userId});

  final String userId;

  @override
  State<ReportNotificationsPage> createState() =>
      _ReportNotificationsPageState();
}

class _ReportNotificationsPageState extends State<ReportNotificationsPage> {
  final _repository = ReportRepository();
  late final _reports = _repository.watchMyReports(widget.userId);
  late final _reads = _repository.watchNotificationReads(widget.userId);

  Timestamp? _latestChange(Map<String, dynamic> report) {
    Timestamp? latest;
    for (final field in [
      'createdAt',
      'reviewedAt',
      'assignedAt',
      'startedAt',
      'submittedAt',
      'repairReviewedAt',
      'citizenReviewedAt',
    ]) {
      final value = report[field];
      if (value is Timestamp &&
          (latest == null || value.compareTo(latest) > 0)) {
        latest = value;
      }
    }
    return latest;
  }

  String _message(Object? status) => switch (status) {
    'received' => 'Recibimos tu reporte',
    'channeled' => 'Tu reporte fue canalizado',
    'rejected' => 'Tu reporte fue rechazado',
    'assigned' => 'Tu reporte fue asignado al personal municipal',
    'inProgress' => 'Tu reporte está en atención',
    'pendingReview' => 'La reparación está pendiente de revisión',
    'resolved' => 'La reparación ya fue aprobada',
    'closed' => 'Tu reporte quedó cerrado',
    _ => 'Tu reporte se actualizó',
  };

  Future<void> _markRead(String reportId, Timestamp changedAt) async {
    try {
      await _repository.markNotificationRead(
        userId: widget.userId,
        reportId: reportId,
        seenAt: changedAt,
      );
    } on FirebaseException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo marcar como leído (${error.code}).'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notificaciones')),
      body: StreamBuilder(
        stream: _reports,
        builder: (context, reportsSnapshot) {
          if (reportsSnapshot.hasError) {
            return const Center(
              child: Text('No se pudieron cargar los avisos.'),
            );
          }

          final reports = reportsSnapshot.data?.docs;
          if (reports == null) {
            return const Center(child: CircularProgressIndicator());
          }

          final notices = [
            for (final report in reports)
              (report: report, changedAt: _latestChange(report.data())),
          ].where((notice) => notice.changedAt != null).toList();

          notices.sort(
            (first, second) => second.changedAt!.compareTo(first.changedAt!),
          );

          if (notices.isEmpty) {
            return const Center(
              child: Text('Todavía no tienes notificaciones.'),
            );
          }

          return StreamBuilder(
            stream: _reads,
            builder: (context, readsSnapshot) {
              if (readsSnapshot.hasError) {
                return const Center(
                  child: Text('No se pudo consultar qué avisos ya leíste.'),
                );
              }

              final receipts = readsSnapshot.data?.docs;
              if (receipts == null) {
                return const Center(child: CircularProgressIndicator());
              }

              final seenByReport = {
                for (final receipt in receipts)
                  receipt.id: receipt.data()['seenAt'] as Timestamp?,
              };

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: notices.length,
                itemBuilder: (context, index) {
                  final notice = notices[index];
                  final report = notice.report;
                  final data = report.data();
                  final changedAt = notice.changedAt!;
                  final seenAt = seenByReport[report.id];
                  final isNew =
                      seenAt == null || seenAt.compareTo(changedAt) < 0;

                  final date = changedAt.toDate().toLocal();
                  final localizations = MaterialLocalizations.of(context);
                  final dateText = localizations.formatShortDate(date);
                  final timeText = localizations.formatTimeOfDay(
                    TimeOfDay.fromDateTime(date),
                  );

                  return Card(
                    child: ListTile(
                      leading: Icon(
                        isNew
                            ? Icons.notifications_active_outlined
                            : Icons.notifications_none,
                      ),
                      title: Text(_message(data['status'])),
                      subtitle: Text(
                        '${friendlyFolioFromStored('${data['folio']}')}\n$dateText · $timeText',
                      ),
                      trailing: isNew ? const Text('Nuevo') : null,
                      onTap: isNew
                          ? () => _markRead(report.id, changedAt)
                          : null,
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
