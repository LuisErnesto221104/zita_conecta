import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show Rect;

import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image/image.dart' as img;

enum PrivacyRegionKind { face, plate, manual }

class PrivacyRegion {
  const PrivacyRegion(this.rect, this.kind);

  /// Zona en píxeles de la imagen normalizada.
  final Rect rect;
  final PrivacyRegionKind kind;
}

class PrivacyAnalysis {
  const PrivacyAnalysis({
    required this.image,
    required this.width,
    required this.height,
    required this.regions,
    required this.automatic,
  });

  /// Foto con la orientación ya aplicada; las zonas usan sus coordenadas.
  final Uint8List image;
  final int width;
  final int height;
  final List<PrivacyRegion> regions;

  /// `true` si se ejecutó la detección automática (Android e iOS).
  final bool automatic;
}

/// ¿El texto reconocido parece una placa vehicular?
///
/// Las placas mexicanas tienen de 5 a 8 caracteres entre letras y números,
/// por ejemplo `ABC-123-D` o `ABC1234`.
@visibleForTesting
bool looksLikePlate(String text) {
  final compact = text.toUpperCase().replaceAll(RegExp(r'[\s\-·.]'), '');
  if (compact.length < 5 || compact.length > 8) return false;
  if (!RegExp(r'^[A-Z0-9]+$').hasMatch(compact)) return false;
  final letters = RegExp('[A-Z]').allMatches(compact).length;
  final digits = RegExp('[0-9]').allMatches(compact).length;
  return letters >= 1 && digits >= 2;
}

/// Agranda una zona para cubrir bien el rostro o la placa y la recorta a la
/// imagen.
Rect expandRegion(Rect rect, int width, int height, {double factor = 0.25}) {
  final dx = rect.width * factor;
  final dy = rect.height * factor;
  return Rect.fromLTRB(
    math.max(0, rect.left - dx),
    math.max(0, rect.top - dy),
    math.min(width.toDouble(), rect.right + dx),
    math.min(height.toDouble(), rect.bottom + dy),
  );
}

/// Detecta rostros y placas en el teléfono, sin internet, y los difumina
/// antes de que la foto salga del dispositivo.
class PhotoPrivacyService {
  const PhotoPrivacyService();

  static bool get supportsAutomaticDetection =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<PrivacyAnalysis> analyze(Uint8List bytes) async {
    final normalized = await compute(_normalize, bytes);
    final width = normalized.width;
    final height = normalized.height;

    if (!supportsAutomaticDetection) {
      return PrivacyAnalysis(
        image: normalized.bytes,
        width: width,
        height: height,
        regions: const [],
        automatic: false,
      );
    }

    final regions = <PrivacyRegion>[];
    final directory = await Directory.systemTemp.createTemp('zita_privacy');
    final file = File('${directory.path}/foto.jpg');
    final faceDetector = FaceDetector(
      options: FaceDetectorOptions(
        performanceMode: FaceDetectorMode.accurate,
        minFaceSize: 0.05,
      ),
    );
    final textRecognizer = TextRecognizer();

    try {
      await file.writeAsBytes(normalized.bytes);
      final input = InputImage.fromFilePath(file.path);

      for (final face in await faceDetector.processImage(input)) {
        regions.add(
          PrivacyRegion(
            expandRegion(face.boundingBox, width, height),
            PrivacyRegionKind.face,
          ),
        );
      }

      final text = await textRecognizer.processImage(input);
      for (final block in text.blocks) {
        for (final line in block.lines) {
          final box = line.boundingBox;
          if (box.height <= 0 || box.width / box.height < 1.5) continue;
          if (!looksLikePlate(line.text)) continue;
          regions.add(
            PrivacyRegion(
              expandRegion(box, width, height, factor: 0.35),
              PrivacyRegionKind.plate,
            ),
          );
        }
      }
    } catch (error) {
      debugPrint('No se pudo analizar la privacidad de la foto: $error');
    } finally {
      await faceDetector.close();
      await textRecognizer.close();
      await directory.delete(recursive: true).catchError((_) => directory);
    }

    return PrivacyAnalysis(
      image: normalized.bytes,
      width: width,
      height: height,
      regions: regions,
      automatic: true,
    );
  }

  /// Difumina las zonas indicadas y devuelve la foto en JPEG.
  Future<Uint8List> apply(Uint8List image, List<Rect> regions) {
    if (regions.isEmpty) return SynchronousFuture(image);
    return compute(_blur, (
      image: image,
      regions: [
        for (final rect in regions)
          (
            x: rect.left.round(),
            y: rect.top.round(),
            w: rect.width.round(),
            h: rect.height.round(),
          ),
      ],
    ));
  }
}

typedef _Normalized = ({Uint8List bytes, int width, int height});

_Normalized _normalize(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    throw const FormatException('La foto no se pudo leer.');
  }
  final oriented = img.bakeOrientation(decoded);
  return (
    bytes: img.encodeJpg(oriented, quality: 80),
    width: oriented.width,
    height: oriented.height,
  );
}

typedef _BlurRequest = ({
  Uint8List image,
  List<({int x, int y, int w, int h})> regions,
});

Uint8List _blur(_BlurRequest request) {
  final image = img.decodeImage(request.image);
  if (image == null) {
    throw const FormatException('La foto no se pudo leer.');
  }

  for (final region in request.regions) {
    final x = region.x.clamp(0, image.width - 1);
    final y = region.y.clamp(0, image.height - 1);
    final w = math.min(region.w, image.width - x);
    final h = math.min(region.h, image.height - y);
    if (w < 2 || h < 2) continue;

    // Pixelado fuerte más desenfoque: no se puede revertir.
    final patch = img.copyCrop(image, x: x, y: y, width: w, height: h);
    img.pixelate(patch, size: math.max(6, math.max(w, h) ~/ 8));
    img.gaussianBlur(patch, radius: math.max(4, math.min(w, h) ~/ 10));
    img.compositeImage(image, patch, dstX: x, dstY: y);
  }

  return img.encodeJpg(image, quality: 70);
}
