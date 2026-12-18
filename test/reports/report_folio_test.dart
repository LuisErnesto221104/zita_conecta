import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zita_conecta/reports/report_folio.dart';

void main() {
  group('friendlyFolio', () {
    test('usa la fecha y los primeros 6 caracteres del id', () {
      expect(
        friendlyFolio('a1b2c3d4e5f6g7h8i9j0', DateTime(2026, 12, 7)),
        'ZC-261207-A1B2C3',
      );
    });

    test('convierte el folio guardado REP-<id>', () {
      expect(
        friendlyFolioFromStored('REP-xyZ123abc', DateTime(2026, 1, 2)),
        'ZC-260102-XYZ123',
      );
      expect(friendlyFolioFromStored('ZC-260102-XYZ123'), 'ZC-260102-XYZ123');
    });

    test('reportFolio toma createdAt del documento', () {
      final data = {'createdAt': Timestamp.fromDate(DateTime(2025, 5, 9))};
      expect(reportFolio('qwertyuiop', data), 'ZC-250509-QWERTY');
    });
  });
}
