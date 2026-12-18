import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zita_conecta/reports/report_history.dart';

Timestamp _day(int day) => Timestamp.fromDate(DateTime(2026, 12, day));

void main() {
  test('reporte rechazado muestra el motivo como problema', () {
    final history = buildReportHistory({
      'status': 'rejected',
      'departmentId': null,
      'createdAt': _day(1),
      'reviewedAt': _day(2),
      'reviewNote': 'La foto no muestra el bache',
    });

    expect(history.map((entry) => entry.title), [
      'Reporte enviado',
      'Rechazado',
    ]);
    expect(history.last.isProblem, isTrue);
    expect(history.last.note, 'La foto no muestra el bache');
  });

  test('tras reenviar, el rechazo anterior queda en el historial', () {
    final history = buildReportHistory({
      'status': 'received',
      'departmentId': null,
      'createdAt': _day(1),
      'reviewedAt': _day(2),
      'reviewNote': 'Falta la ubicación exacta',
      'resubmittedAt': _day(3),
      'previousRejections': [
        {'note': 'Falta la ubicación exacta', 'at': _day(2)},
      ],
    });

    expect(history.map((entry) => entry.title), [
      'Reporte enviado',
      'Rechazado',
      'Corregido y reenviado a revisión',
    ]);
  });

  test('flujo completo en orden cronológico', () {
    final history = buildReportHistory({
      'status': 'closed',
      'departmentId': 'obras',
      'createdAt': _day(1),
      'reviewedAt': _day(2),
      'assignedAt': _day(3),
      'startedAt': _day(4),
      'submittedAt': _day(5),
      'repairReviewedAt': _day(6),
      'citizenReviewedAt': _day(7),
    });

    expect(history, hasLength(7));
    expect(history.any((entry) => entry.isProblem), isFalse);
    expect(history.last.title, 'Confirmaste la solución');
  });
}
