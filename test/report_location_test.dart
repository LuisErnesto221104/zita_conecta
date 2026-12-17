import 'package:flutter_test/flutter_test.dart';
import 'package:zita_conecta/reports/view/report_location_card.dart';

void main() {
  test('directionsUri apunta a la navegación con el destino exacto', () {
    final uri = directionsUri(19.436571, -100.356392);

    expect(uri.host, 'www.google.com');
    expect(uri.path, '/maps/dir/');
    expect(uri.queryParameters['api'], '1');
    expect(uri.queryParameters['destination'], '19.436571,-100.356392');
  });
}
