import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:zita_conecta/reports/incident_repository.dart';
import 'package:zita_conecta/reports/report_status_catalog.dart';

/// Estatus que cuentan como reporte terminado.
const finishedStatuses = {'closed', 'rejected'};

DateTime? reportDate(Map<String, dynamic> report) {
  final created = report['createdAt'];
  return created is Timestamp ? created.toDate() : null;
}

/// Reportes creados dentro del rango (fechas inclusivas, por día).
List<Map<String, dynamic>> filterByDate(
  Iterable<Map<String, dynamic>> reports, {
  DateTime? from,
  DateTime? to,
}) {
  final start = from == null ? null : DateTime(from.year, from.month, from.day);
  final end = to == null ? null : DateTime(to.year, to.month, to.day + 1);

  return [
    for (final report in reports)
      if (_inRange(reportDate(report), start, end)) report,
  ];
}

bool _inRange(DateTime? date, DateTime? start, DateTime? end) {
  if (start == null && end == null) return true;
  if (date == null) return false;
  if (start != null && date.isBefore(start)) return false;
  if (end != null && !date.isBefore(end)) return false;
  return true;
}

Map<String, int> countBy(
  Iterable<Map<String, dynamic>> reports,
  String Function(Map<String, dynamic>) label,
) {
  final counts = <String, int>{};
  for (final report in reports) {
    counts.update(label(report), (value) => value + 1, ifAbsent: () => 1);
  }
  return counts;
}

/// Días promedio entre la creación y el cierre confirmado por el ciudadano.
double? averageDaysToClose(Iterable<Map<String, dynamic>> reports) {
  var total = 0.0;
  var count = 0;
  for (final report in reports) {
    if (report['status'] != 'closed') continue;
    final created = reportDate(report);
    final closed = report['citizenReviewedAt'];
    if (created == null || closed is! Timestamp) continue;
    total += closed.toDate().difference(created).inMinutes / (60 * 24);
    count++;
  }
  return count == 0 ? null : total / count;
}

String _csvCell(Object? value) {
  final text = value?.toString() ?? '';
  if (text.contains(RegExp(r'[",\n\r]'))) {
    return '"${text.replaceAll('"', '""')}"';
  }
  return text;
}

String _date(DateTime? date) {
  if (date == null) return '';
  String two(int value) => value.toString().padLeft(2, '0');
  return '${date.year}-${two(date.month)}-${two(date.day)} '
      '${two(date.hour)}:${two(date.minute)}';
}

/// CSV de los reportes para abrir en Excel u hojas de cálculo.
///
/// No incluye datos personales del ciudadano.
String reportsToCsv(
  Iterable<({String id, Map<String, dynamic> data})> reports, {
  Map<String, String> departments = const {},
  Map<String, dynamic>? statusLabels,
}) {
  final rows = <List<Object?>>[
    [
      'Folio',
      'Fecha',
      'Categoría',
      'Estatus',
      'Departamento',
      'Prioridad sugerida',
      'Latitud',
      'Longitud',
    ],
  ];

  for (final report in reports) {
    final data = report.data;
    final location = data['location'];
    final departmentId = data['departmentId'];
    rows.add([
      data['folio'] ?? 'REP-${report.id}',
      _date(reportDate(data)),
      data['category'],
      reportStatusLabel(data['status'], statusLabels),
      departmentId is String
          ? departments[departmentId] ?? departmentId
          : 'Sin canalizar',
      incidentPriorities[data['suggestedPriority']] ?? '',
      location is GeoPoint ? location.latitude.toStringAsFixed(6) : '',
      location is GeoPoint ? location.longitude.toStringAsFixed(6) : '',
    ]);
  }

  // BOM para que Excel reconozca los acentos.
  return '﻿${rows.map((row) => row.map(_csvCell).join(',')).join('\r\n')}\r\n';
}
