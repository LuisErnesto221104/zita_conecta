import 'package:cloud_firestore/cloud_firestore.dart';

const reportStatusDefaults = <String, String>{
  'received': 'Recibido',
  'channeled': 'Canalizado',
  'assigned': 'Asignado',
  'inProgress': 'En atención',
  'pendingReview': 'Pendiente de revisión',
  'resolved': 'Resuelto',
  'closed': 'Cerrado',
  'rejected': 'Rechazado',
};

String reportStatusLabel(Object? status, [Map<String, dynamic>? configured]) {
  final customLabel = configured?[status];
  if (customLabel is String && customLabel.trim().isNotEmpty) {
    return customLabel;
  }
  return reportStatusDefaults[status] ?? 'Sin estatus';
}

class ReportStatusCatalog {
  final _document = FirebaseFirestore.instance
      .collection('report_settings')
      .doc('status_labels');

  Stream<Map<String, dynamic>> watchLabels() =>
      _document.snapshots().map((snapshot) => snapshot.data() ?? {});

  Future<void> saveLabel(String key, String label) =>
      _document.set({key: label}, SetOptions(merge: true));
}
