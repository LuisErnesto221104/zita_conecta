import 'package:cloud_firestore/cloud_firestore.dart';

/// Folio corto y legible para el ciudadano, por ejemplo `ZC-261217-7K3Q9A`.
///
/// Se calcula a partir del id del documento y la fecha de creación, así que
/// no requiere contadores en el servidor, funciona sin conexión y también se
/// aplica a los reportes que ya existían (cuyo folio guardado es `REP-<id>`).
String friendlyFolio(String reportId, [DateTime? createdAt]) {
  final date = createdAt ?? DateTime.now();
  String two(int value) => value.toString().padLeft(2, '0');
  final day = '${two(date.year % 100)}${two(date.month)}${two(date.day)}';
  final code = reportId.length > 6 ? reportId.substring(0, 6) : reportId;
  return 'ZC-$day-${code.toUpperCase()}';
}

/// Folio amigable de un documento de `reports`.
String reportFolio(String reportId, Map<String, dynamic> data) {
  final createdAt = data['createdAt'];
  return friendlyFolio(
    reportId,
    createdAt is Timestamp ? createdAt.toDate() : null,
  );
}

/// Convierte el folio guardado (`REP-<id>`) al formato amigable.
String friendlyFolioFromStored(String storedFolio, [DateTime? createdAt]) {
  const prefix = 'REP-';
  if (!storedFolio.startsWith(prefix)) return storedFolio;
  return friendlyFolio(storedFolio.substring(prefix.length), createdAt);
}
