import 'package:flutter_test/flutter_test.dart';
import 'package:zita_conecta/reports/report_assistant.dart';

void main() {
  group('ReportSuggestion.fromMap', () {
    test('lee una sugerencia válida', () {
      final suggestion = ReportSuggestion.fromMap({
        'valid': true,
        'reason': '',
        'category': 'Baches',
        'priority': 'high',
        'description': ' Hay un bache grande en el carril. ',
      });

      expect(suggestion.valid, isTrue);
      expect(suggestion.category, 'Baches');
      expect(suggestion.priority, 'high');
      expect(suggestion.description, 'Hay un bache grande en el carril.');
    });

    test('una foto rechazada conserva el motivo', () {
      final suggestion = ReportSuggestion.fromMap({
        'valid': false,
        'reason': 'La foto es una selfie.',
        'category': null,
        'priority': null,
        'description': '',
      });

      expect(suggestion.valid, isFalse);
      expect(suggestion.reason, 'La foto es una selfie.');
      expect(suggestion.category, isNull);
      expect(suggestion.priority, isNull);
    });

    test('datos incompletos no se tratan como válidos', () {
      final suggestion = ReportSuggestion.fromMap({});

      expect(suggestion.valid, isFalse);
      expect(suggestion.category, isNull);
      expect(suggestion.description, isEmpty);
    });
  });
}
