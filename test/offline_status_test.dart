import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zita_conecta/reports/view/offline_status_banner.dart';

void main() {
  test('hasNetwork distingue entre sin conexión y con red', () {
    expect(hasNetwork([ConnectivityResult.none]), isFalse);
    expect(hasNetwork([]), isFalse);
    expect(hasNetwork([ConnectivityResult.wifi]), isTrue);
    expect(
      hasNetwork([ConnectivityResult.none, ConnectivityResult.mobile]),
      isTrue,
    );
  });

  group('offlineBannerText', () {
    test('sin aviso cuando hay conexión y nada pendiente', () {
      expect(offlineBannerText(online: true, pending: 0), isNull);
    });

    test('sin conexión explica que se puede reportar', () {
      expect(
        offlineBannerText(online: false, pending: 0),
        contains('se guardan en el teléfono'),
      );
    });

    test('cuenta los reportes pendientes', () {
      expect(
        offlineBannerText(online: false, pending: 1),
        contains('1 reporte pendiente de envío'),
      );
      expect(
        offlineBannerText(online: false, pending: 3),
        contains('3 reportes pendientes de envío'),
      );
      expect(
        offlineBannerText(online: true, pending: 2),
        'Enviando 2 reportes guardados…',
      );
    });
  });
}
