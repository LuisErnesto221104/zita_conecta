import 'package:cloud_firestore/cloud_firestore.dart';

/// Categorías con las que arranca el catálogo antes de que el administrador
/// configure las suyas.
const defaultReportCategories = [
  'Baches',
  'Alumbrado público',
  'Basura',
  'Fugas de agua',
  'Señalización',
  'Parques y jardines',
];

class ReportCategory {
  const ReportCategory({
    required this.id,
    required this.name,
    required this.active,
  });

  final String id;
  final String name;
  final bool active;
}

/// Catálogo de categorías de reporte guardado en Firestore.
///
/// Solo el administrador puede escribirlo (ver firestore.rules). Mientras la
/// colección esté vacía se usan [defaultReportCategories].
class ReportCategoryCatalog {
  ReportCategoryCatalog({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('report_categories');

  static List<ReportCategory> parse(
    Iterable<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
  ) {
    final categories = <ReportCategory>[];
    for (final document in documents) {
      final data = document.data();
      final name = data['name'];
      if (name is! String || name.trim().isEmpty) continue;
      categories.add(
        ReportCategory(
          id: document.id,
          name: name.trim(),
          active: data['active'] != false,
        ),
      );
    }
    categories.sort(
      (first, second) =>
          first.name.toLowerCase().compareTo(second.name.toLowerCase()),
    );
    return categories;
  }

  /// Todas las categorías, incluidas las desactivadas (vista del admin).
  Stream<List<ReportCategory>> watchAll() =>
      _collection.snapshots().map((snapshot) => parse(snapshot.docs));

  /// Nombres de las categorías activas, para los formularios y filtros.
  Stream<List<String>> watchActiveNames() => watchAll().map((categories) {
    if (categories.isEmpty) return defaultReportCategories;
    return [
      for (final category in categories)
        if (category.active) category.name,
    ];
  });

  Future<void> add(String name) => _collection.add({
    'name': name.trim(),
    'active': true,
    'updatedAt': FieldValue.serverTimestamp(),
  });

  Future<void> rename(String id, String name) => _collection.doc(id).update({
    'name': name.trim(),
    'updatedAt': FieldValue.serverTimestamp(),
  });

  Future<void> setActive(String id, {required bool active}) => _collection
      .doc(id)
      .update({'active': active, 'updatedAt': FieldValue.serverTimestamp()});

  /// Copia las categorías iniciales a Firestore para poder editarlas.
  Future<void> seedDefaults() {
    final batch = _firestore.batch();
    for (final name in defaultReportCategories) {
      batch.set(_collection.doc(), {
        'name': name,
        'active': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    return batch.commit();
  }
}
