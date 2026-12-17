import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_functions/cloud_functions.dart';

/// Lo que el asistente con IA propone a partir de la foto.
class ReportSuggestion {
  const ReportSuggestion({
    required this.valid,
    required this.reason,
    this.category,
    this.priority,
    this.description = '',
  });

  factory ReportSuggestion.fromMap(Map<Object?, Object?> data) {
    String? text(Object? value) =>
        value is String && value.trim().isNotEmpty ? value.trim() : null;

    return ReportSuggestion(
      valid: data['valid'] == true,
      reason: text(data['reason']) ?? '',
      category: text(data['category']),
      priority: text(data['priority']),
      description: text(data['description']) ?? '',
    );
  }

  /// `false` si la foto no muestra un problema urbano o es inapropiada.
  final bool valid;

  /// Motivo del rechazo, para mostrarlo al ciudadano.
  final String reason;

  final String? category;

  /// `low`, `medium`, `high` o `urgent`. Solo orienta al municipio.
  final String? priority;

  final String description;
}

/// Llama a la Cloud Function `suggestReport`.
///
/// La llave del modelo vive en el servidor. Si no hay conexión o el servicio
/// falla, [suggest] devuelve `null` y el ciudadano llena el reporte a mano.
class ReportAssistant {
  ReportAssistant({FirebaseFunctions? functions})
    : _functions = functions ?? FirebaseFunctions.instance;

  final FirebaseFunctions _functions;

  Future<ReportSuggestion?> suggest({
    required Uint8List photo,
    required List<String> categories,
  }) async {
    if (categories.isEmpty) return null;
    try {
      final callable = _functions.httpsCallable(
        'suggestReport',
        options: HttpsCallableOptions(timeout: const Duration(seconds: 30)),
      );
      final result = await callable
          .call<Map<Object?, Object?>>({
            'image': base64Encode(photo),
            'categories': categories,
          })
          .timeout(const Duration(seconds: 35));
      return ReportSuggestion.fromMap(result.data);
    } on FirebaseFunctionsException {
      return null;
    } on TimeoutException {
      return null;
    }
  }
}
