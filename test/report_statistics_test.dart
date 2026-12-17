import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zita_conecta/admin/report_statistics.dart';

Timestamp at(int year, int month, int day, [int hour = 12]) =>
    Timestamp.fromDate(DateTime(year, month, day, hour));

void main() {
  final reports = [
    {
      'folio': 'REP-1',
      'category': 'Baches',
      'status': 'closed',
      'createdAt': at(2026, 12, 1),
      'citizenReviewedAt': at(2026, 12, 4),
      'departmentId': 'obras',
      'suggestedPriority': 'high',
      'location': const GeoPoint(19.436571, -100.356392),
    },
    {
      'folio': 'REP-2',
      'category': 'Basura, lote "baldío"',
      'status': 'received',
      'createdAt': at(2026, 12, 10),
      'departmentId': null,
    },
    {'folio': 'REP-3', 'category': 'Baches', 'status': 'received'},
  ];

  test('filterByDate incluye ambos extremos del rango', () {
    expect(
      filterByDate(
        reports,
        from: DateTime(2026, 12, 1),
        to: DateTime(2026, 12, 1),
      ).map((report) => report['folio']),
      ['REP-1'],
    );
    expect(filterByDate(reports), hasLength(3));
  });

  test('countBy agrupa por la etiqueta indicada', () {
    expect(
      countBy(reports, (report) => report['category'] as String),
      {'Baches': 2, 'Basura, lote "baldío"': 1},
    );
  });

  test('averageDaysToClose usa solo los reportes cerrados', () {
    expect(averageDaysToClose(reports), closeTo(3, 0.01));
    expect(averageDaysToClose(reports.skip(1)), isNull);
  });

  test('reportsToCsv escapa comas y comillas y omite datos personales', () {
    final csv = reportsToCsv(
      [
        for (final (index, report) in reports.indexed)
          (id: '$index', data: {...report, 'ownerId': 'secreto'}),
      ],
      departments: {'obras': 'Obras Públicas'},
    );
    final lines = csv.substring(1).trim().split('\r\n');

    expect(csv.startsWith('﻿'), isTrue);
    expect(lines.first, startsWith('Folio,Fecha,Categoría,Estatus'));
    expect(lines[1], contains('Obras Públicas'));
    expect(lines[1], contains('Alta'));
    expect(lines[1], contains('19.436571'));
    expect(lines[2], contains('"Basura, lote ""baldío"""'));
    expect(lines[2], contains('Sin canalizar'));
    expect(csv, isNot(contains('secreto')));
  });
}
