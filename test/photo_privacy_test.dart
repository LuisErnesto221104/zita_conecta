import 'dart:ui' show Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:zita_conecta/reports/privacy/photo_privacy_service.dart';

void main() {
  group('looksLikePlate', () {
    test('reconoce formatos de placa mexicana', () {
      expect(looksLikePlate('ABC-123-D'), isTrue);
      expect(looksLikePlate('ABC 1234'), isTrue);
      expect(looksLikePlate('pxa-12-34'), isTrue);
    });

    test('descarta texto que no es placa', () {
      expect(looksLikePlate('ALTO'), isFalse);
      expect(looksLikePlate('Calle Hidalgo'), isFalse);
      expect(looksLikePlate('12345'), isFalse);
      expect(looksLikePlate('ABCDEFG'), isFalse);
      expect(looksLikePlate('ABC-123-DEFG'), isFalse);
    });
  });

  test('expandRegion agranda la zona sin salir de la imagen', () {
    final rect = expandRegion(const Rect.fromLTWH(0, 10, 40, 20), 100, 50);
    expect(rect.left, 0);
    expect(rect.top, 5);
    expect(rect.right, 50);
    expect(rect.bottom, 35);
  });

  group('PhotoPrivacyService', () {
    const service = PhotoPrivacyService();

    img.Image stripes() {
      final image = img.Image(width: 120, height: 80);
      for (var y = 0; y < image.height; y++) {
        for (var x = 0; x < image.width; x++) {
          final on = (x ~/ 2).isEven;
          image.setPixelRgb(x, y, on ? 255 : 0, on ? 255 : 0, on ? 255 : 0);
        }
      }
      return image;
    }

    num contrast(img.Image image, int x0, int y0, int size) {
      num minimum = 255;
      num maximum = 0;
      for (var y = y0; y < y0 + size; y++) {
        for (var x = x0; x < x0 + size; x++) {
          final value = image.getPixel(x, y).r;
          if (value < minimum) minimum = value;
          if (value > maximum) maximum = value;
        }
      }
      return maximum - minimum;
    }

    test('sin detección automática solo normaliza la foto', () async {
      final analysis = await service.analyze(img.encodeJpg(stripes()));

      expect(analysis.automatic, isFalse);
      expect(analysis.regions, isEmpty);
      expect(analysis.width, 120);
      expect(analysis.height, 80);
    });

    test('apply difumina solo las zonas indicadas', () async {
      final original = img.encodePng(stripes());
      final protected = await service.apply(original, [
        const Rect.fromLTWH(0, 0, 60, 80),
      ]);
      final result = img.decodeImage(protected)!;

      expect(result.width, 120);
      expect(result.height, 80);
      // Dentro de la zona las rayas desaparecen; fuera se conservan.
      expect(contrast(result, 20, 30, 10), lessThan(120));
      expect(contrast(result, 90, 30, 10), greaterThan(150));
    });

    test('apply sin zonas devuelve la misma foto', () async {
      final original = img.encodeJpg(stripes());
      expect(await service.apply(original, const []), same(original));
    });
  });
}
