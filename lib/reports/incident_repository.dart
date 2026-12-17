import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

const incidentPriorities = <String, String>{
  'urgent': 'Urgente',
  'high': 'Alta',
  'medium': 'Media',
  'low': 'Baja',
};

String incidentStatus(Object? status) => switch (status) {
  'channeled' => 'Canalizado',
  'assigned' => 'Asignado',
  'inProgress' => 'En atención',
  'pendingReview' => 'Pendiente de revisión',
  'resolved' => 'Resuelto',
  'closed' => 'Cerrado',
  _ => 'Sin estado publicado',
};

class IncidentRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _profile(String id) =>
      _firestore.collection('incident_profiles').doc(id);

  DocumentReference<Map<String, dynamic>> _marker(String id) =>
      _firestore.collection('public_incidents').doc(id);

  CollectionReference<Map<String, dynamic>> _updates(String id) =>
      _firestore.collection('reports').doc(id).collection('community_updates');

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchProfile(String id) =>
      _profile(id).snapshots();

  Stream<QuerySnapshot<Map<String, dynamic>>> watchDepartmentProfiles(
    String departmentId,
  ) => _firestore
      .collection('incident_profiles')
      .where('departmentId', isEqualTo: departmentId)
      .snapshots();

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchMarker(String id) =>
      _marker(id).snapshots();

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchConfirmation(
    String id,
    String userId,
  ) => _marker(id).collection('confirmations').doc(userId).snapshots();

  DocumentReference<Map<String, dynamic>> _priorityReview(String id) =>
      _firestore
          .collection('reports')
          .doc(id)
          .collection('priority_review')
          .doc('current');

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchPriorityReview(
    String id,
  ) => _priorityReview(id).snapshots();

  Stream<QuerySnapshot<Map<String, dynamic>>> watchUpdates(String id) =>
      _updates(id).orderBy('createdAt', descending: true).snapshots();

  Future<void> sendUpdate({
    required String id,
    required String userId,
    required String note,
    required Uint8List photo,
  }) {
    final update = _updates(id).doc(userId);
    return _firestore.runTransaction<void>((transaction) async {
      final previous = await transaction.get(update);
      if (previous.data()?['status'] == 'pending') {
        throw StateError('Ya tienes una aportación pendiente de revisión.');
      }

      transaction.set(update, {
        'authorId': userId,
        'note': note.trim(),
        'photo': Blob(photo),
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> markUpdateReviewed(String id, String userId) {
    return _updates(id).doc(userId).update({
      'status': 'reviewed',
      'reviewedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> changePriority({
    required String id,
    required String priority,
    required String reason,
  }) {
    final batch = _firestore.batch();
    batch.update(_profile(id), {
      'priority': priority,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.set(_priorityReview(id), {
      'priority': priority,
      'note': reason.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return batch.commit();
  }

  Future<void> publishProfile({
    required String id,
    required String summary,
    required String priority,
  }) {
    final report = _firestore.collection('reports').doc(id);
    final profile = _profile(id);
    final marker = _marker(id);

    return _firestore.runTransaction<void>((transaction) async {
      final reportData = (await transaction.get(report)).data();
      final current = (await transaction.get(profile)).data();
      final markerData = (await transaction.get(marker)).data();
      final departmentId = reportData?['departmentId'];
      final status = reportData?['status'];

      if (departmentId is! String || status is! String || markerData == null) {
        throw StateError('El folio necesita estar canalizado y publicado.');
      }

      if (current == null) {
        transaction.set(profile, {
          'summary': summary.trim(),
          'priority': priority,
          'departmentId': departmentId,
          'status': status,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        transaction.update(profile, {
          'summary': summary.trim(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      if (!markerData.containsKey('isOpen') &&
          !markerData.containsKey('confirmationCount') &&
          status != 'closed') {
        transaction.update(marker, {'isOpen': true, 'confirmationCount': 0});
      }
    });
  }
}
