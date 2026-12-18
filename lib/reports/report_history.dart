import 'package:cloud_firestore/cloud_firestore.dart';

class ReportHistoryEntry {
  const ReportHistoryEntry({
    required this.at,
    required this.title,
    this.note,
    this.isProblem = false,
  });

  final DateTime at;
  final String title;
  final String? note;

  final bool isProblem;
}

DateTime? _date(Object? value) => value is Timestamp ? value.toDate() : null;

String? _text(Object? value) =>
    value is String && value.trim().isNotEmpty ? value.trim() : null;

List<ReportHistoryEntry> buildReportHistory(Map<String, dynamic> report) {
  final status = report['status'];
  final entries = <ReportHistoryEntry>[];

  void add(Object? at, String title, {Object? note, bool problem = false}) {
    final date = _date(at);
    if (date == null) return;
    entries.add(
      ReportHistoryEntry(
        at: date,
        title: title,
        note: _text(note),
        isProblem: problem,
      ),
    );
  }

  add(report['createdAt'], 'Reporte enviado');

  final rejections = report['previousRejections'];
  if (rejections is List) {
    for (final rejection in rejections) {
      if (rejection is Map) {
        add(
          rejection['at'],
          'Rechazado',
          note: rejection['note'],
          problem: true,
        );
      }
    }
  }

  final resubmittedAt = _date(report['resubmittedAt']);
  add(report['resubmittedAt'], 'Corregido y reenviado a revisión');

  final reviewedAt = _date(report['reviewedAt']);
  final reviewIsCurrent =
      reviewedAt != null &&
      (resubmittedAt == null || reviewedAt.isAfter(resubmittedAt));
  if (reviewIsCurrent) {
    final departmentId = report['departmentId'];
    final rejected = status == 'rejected' || departmentId == null;
    add(
      report['reviewedAt'],
      rejected ? 'Rechazado' : 'Revisado y canalizado al área',
      note: report['reviewNote'],
      problem: rejected,
    );
  }

  add(report['assignedAt'], 'Asignado a personal del área');
  add(report['startedAt'], 'El personal comenzó la atención');
  add(report['submittedAt'], 'Reparación enviada para revisión');

  final repairApproved = const {'resolved', 'closed'}.contains(status);
  add(
    report['repairReviewedAt'],
    repairApproved
        ? 'El responsable aprobó la reparación'
        : 'El responsable pidió corregir la reparación',
    note: report['repairReviewNote'],
    problem: !repairApproved,
  );

  final closed = status == 'closed';
  add(
    report['citizenReviewedAt'],
    closed ? 'Confirmaste la solución' : 'Indicaste que el problema persiste',
    note: report['citizenReviewNote'],
    problem: !closed,
  );

  entries.sort((first, second) => first.at.compareTo(second.at));
  return entries;
}
