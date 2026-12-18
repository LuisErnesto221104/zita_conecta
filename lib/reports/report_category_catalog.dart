import 'package:cloud_firestore/cloud_firestore.dart';

/// Categorías con las que arranca la app y que se usan mientras el
/// administrador no haya guardado su propio catálogo.
const defaultReportCategories = [
  'Baches',
  'Alumbrado público',
  'Basura',
  'Fugas de agua',
  'Señalización',
  'Parques y jardines',
];

/// Lee la lista guardada; si no existe o está vacía usa las predeterminadas.
List<String> parseCategoryNames(Map<String, dynamic>? data) {
  final names = data?['names'];
  if (names is! List) return defaultReportCategories;
  final parsed = [
    for (final name in names)
      if (name is String && name.trim().isNotEmpty) name.trim(),
  ];
  return parsed.isEmpty ? defaultReportCategories : parsed;
}

/// Valida un nombre nuevo contra la lista actual. Devuelve el error o `null`.
String? validateCategoryName(
  String name,
  List<String> current, {
  String? editing,
}) {
  final trimmed = name.trim();
  if (trimmed.length < 2) return 'Escribe al menos 2 caracteres.';
  if (trimmed.length > 40) return 'Usa máximo 40 caracteres.';
  final duplicated = current.any(
    (other) => other != editing && other.toLowerCase() == trimmed.toLowerCase(),
  );
  return duplicated ? 'Ya existe una categoría con ese nombre.' : null;
}

/// Catálogo de categorías administrable, guardado en un solo documento
/// (`report_settings/categories`) para que las reglas de Firestore puedan
/// validar la categoría de cada reporte nuevo.
class ReportCategoryCatalog {
  ReportCategoryCatalog({FirebaseFirestore? firestore})
    : _document = (firestore ?? FirebaseFirestore.instance)
          .collection('report_settings')
          .doc('categories');

  final DocumentReference<Map<String, dynamic>> _document;

  Stream<List<String>> watchNames() => _document.snapshots().map(
    (snapshot) => parseCategoryNames(snapshot.data()),
  );

  Future<void> _save(List<String> names) => _document.set({
    'names': names,
    'updatedAt': FieldValue.serverTimestamp(),
  });

  Future<void> add(List<String> current, String name) =>
      _save([...current, name.trim()]);

  Future<void> rename(List<String> current, String from, String to) =>
      _save([for (final name in current) name == from ? to.trim() : name]);

  Future<void> delete(List<String> current, String name) {
    final remaining = [...current]..remove(name);
    if (remaining.isEmpty) {
      throw StateError('Debe quedar al menos una categoría.');
    }
    return _save(remaining);
  }
}
