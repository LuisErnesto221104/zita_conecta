import 'package:cloud_firestore/cloud_firestore.dart';

const defaultReportCategories = [
  'Baches',
  'Alumbrado público',
  'Basura',
  'Fugas de agua',
  'Señalización',
  'Parques y jardines',
];

List<String> parseCategoryNames(Map<String, dynamic>? data) {
  final names = data?['names'];
  if (names is! List) return defaultReportCategories;
  final parsed = [
    for (final name in names)
      if (name is String && name.trim().isNotEmpty) name.trim(),
  ];
  return parsed.isEmpty ? defaultReportCategories : parsed;
}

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
