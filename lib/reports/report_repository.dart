import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:zita_conecta/reports/report_category_catalog.dart';
import 'dart:async';

class ReportRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Categorías iniciales; el catálogo vigente lo administra el
  /// administrador (ver [ReportCategoryCatalog]).
  static const categories = defaultReportCategories;

  /// Estados en los que un reporte ya no cuenta como abierto.
  static const finishedStatuses = {'closed', 'rejected'};

  /// Distancia máxima para considerar que dos reportes son del mismo lugar.
  static const duplicateRadiusMeters = 30.0;

  Future<String> createReport({
    required String userId,
    required String category,
    required String description,
    required double latitude,
    required double longitude,
    required Uint8List image,
    void Function(Object error)? onSyncError,
  }) async {
    final document = _firestore.collection('reports').doc();

    final folio = 'REP-${document.id}';
    final batch = _firestore.batch();

    batch.set(document, {
      'ownerId': userId,
      'folio': folio,
      'category': category,
      'description': description.trim(),
      'location': GeoPoint(latitude, longitude),
      'status': 'received',
      'createdAt': FieldValue.serverTimestamp(),
      'departmentId': null,
      'assignedTo': null,
    });

    batch.set(document.collection('evidences').doc('initial'), {
      'photo': Blob(image),
      'createdAt': FieldValue.serverTimestamp(),
    });

    final saved = Completer<String>();

    final subscription = watchMyReports(userId).listen(
      (snapshot) {
        final reportExists = snapshot.docs.any(
          (item) => item.id == document.id,
        );
        if (reportExists && !saved.isCompleted) {
          saved.complete(folio);
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!saved.isCompleted) {
          saved.completeError(error, stackTrace);
        }
      },
    );

    unawaited(
      batch.commit().then<void>(
        (_) {
          if (!saved.isCompleted) saved.complete(folio);
        },
        onError: (Object error, StackTrace stackTrace) {
          if (!saved.isCompleted) {
            saved.completeError(error, stackTrace);
          } else {
            onSyncError?.call(error);
          }
        },
      ),
    );

    try {
      return await saved.future;
    } finally {
      await subscription.cancel();
    }
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchPendingReports() {
    return _firestore
        .collection('reports')
        .where('status', isEqualTo: 'received')
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchPublicIncidents() {
    return _firestore.collection('public_incidents').snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchAllReports() {
    return _firestore.collection('reports').snapshots();
  }

  Future<Uint8List> getInitialPhoto(String reportId) async {
    final document = await _firestore
        .collection('reports')
        .doc(reportId)
        .collection('evidences')
        .doc('initial')
        .get();

    if (!document.exists) {
      throw StateError('El reporte no tiene fotografía');
    }

    return (document.data()!['photo'] as Blob).bytes;
  }

  DocumentReference<Map<String, dynamic>> _incidentProfile(String reportId) =>
      _firestore.collection('incident_profiles').doc(reportId);

  void _writeIncidentStatus(
    Transaction transaction,
    DocumentReference<Map<String, dynamic>> profile,
    bool published,
    String status,
  ) {
    if (published) {
      transaction.update(profile, {
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> _updateReportAndIncident(
    String reportId,
    Map<String, dynamic> changes,
  ) {
    final report = _firestore.collection('reports').doc(reportId);
    final profile = _incidentProfile(reportId);

    return _firestore.runTransaction<void>((transaction) async {
      final published = (await transaction.get(profile)).exists;
      transaction.update(report, changes);
      _writeIncidentStatus(
        transaction,
        profile,
        published,
        changes['status'] as String,
      );
    });
  }

  Future<void> reviewReport({
    required String reportId,
    required String reviewerId,
    String? departmentId,
    required String note,
    String? publicSummary,
    String priority = 'medium',
  }) {
    final report = _firestore.collection('reports').doc(reportId);
    final marker = _firestore.collection('public_incidents').doc(reportId);
    final profile = _incidentProfile(reportId);

    return _firestore.runTransaction<void>((transaction) async {
      final data = (await transaction.get(report)).data();

      if (data == null || data['status'] != 'received') {
        throw StateError('El reporte ya no está pendiente de revisión.');
      }

      if (departmentId != null) {
        final location = data['location'] as GeoPoint;

        transaction.set(marker, {
          'category': data['category'],
          'location': GeoPoint(
            (location.latitude * 1000).round() / 1000,
            (location.longitude * 1000).round() / 1000,
          ),
          'isOpen': true,
          'confirmationCount': 0,
        });

        if (publicSummary != null) {
          transaction.set(profile, {
            'summary': publicSummary.trim(),
            'priority': priority,
            'departmentId': departmentId,
            'status': 'channeled',
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      }

      transaction.update(report, {
        'status': departmentId == null ? 'rejected' : 'channeled',
        'departmentId': departmentId,
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewedBy': reviewerId,
        'reviewNote': note.trim(),
      });
    });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchDepartmentInbox(
    String departmentId, {
    bool onlyUnassigned = true,
  }) {
    var query = _firestore
        .collection('reports')
        .where('departmentId', isEqualTo: departmentId);

    if (onlyUnassigned) {
      query = query.where('status', isEqualTo: 'channeled');
    }

    return query.snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchDepartmentWorkers(
    String departmentId,
  ) {
    return _firestore
        .collection('users')
        .where('departmentId', isEqualTo: departmentId)
        .where('role', isEqualTo: 'municipalWorker')
        .snapshots();
  }

  Future<void> assignToWorker({
    required String reportId,
    required String workerId,
    required String headId,
  }) {
    return _updateReportAndIncident(reportId, {
      'status': 'assigned',
      'assignedTo': workerId,
      'assignedAt': FieldValue.serverTimestamp(),
      'assignedBy': headId,
    });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchAssignedTasks({
    required String workerId,
    required String departmentId,
  }) {
    return _firestore
        .collection('reports')
        .where('assignedTo', isEqualTo: workerId)
        .where('departmentId', isEqualTo: departmentId)
        .snapshots();
  }

  Future<void> startTask({required String reportId, required String workerId}) {
    return _updateReportAndIncident(reportId, {
      'status': 'inProgress',
      'startedAt': FieldValue.serverTimestamp(),
      'startedBy': workerId,
    });
  }

  Future<void> submitRepairEvidence(String reportId, Uint8List photo) {
    final report = _firestore.collection('reports').doc(reportId);
    final evidence = report.collection('evidences').doc();
    final profile = _incidentProfile(reportId);

    return _firestore.runTransaction<void>((transaction) async {
      final published = (await transaction.get(profile)).exists;
      transaction.set(evidence, {
        'photo': Blob(photo),
        'createdAt': FieldValue.serverTimestamp(),
      });
      transaction.update(report, {
        'status': 'pendingReview',
        'repairEvidenceId': evidence.id,
        'submittedAt': FieldValue.serverTimestamp(),
      });
      _writeIncidentStatus(transaction, profile, published, 'pendingReview');
    });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchRepairReviews(
    String departmentId,
  ) {
    return _firestore
        .collection('reports')
        .where('departmentId', isEqualTo: departmentId)
        .where('status', isEqualTo: 'pendingReview')
        .snapshots();
  }

  Future<Uint8List> getRepairPhoto(String reportId, String evidenceId) async {
    final evidence = await _firestore
        .collection('reports')
        .doc(reportId)
        .collection('evidences')
        .doc(evidenceId)
        .get();

    final photo = evidence.data()?['photo'];
    if (photo is! Blob) throw StateError('La evidencia no contiene una foto.');
    return photo.bytes;
  }

  Future<void> reviewRepair({
    required String reportId,
    required String headId,
    required bool approved,
    required String note,
  }) {
    return _updateReportAndIncident(reportId, {
      'status': approved ? 'resolved' : 'inProgress',
      'repairReviewNote': note.trim(),
      'repairReviewedAt': FieldValue.serverTimestamp(),
      'repairReviewedBy': headId,
    });
  }

  Future<void> confirmResolution({
    required String reportId,
    required bool resolved,
    required String note,
  }) {
    final report = _firestore.collection('reports').doc(reportId);
    final marker = _firestore.collection('public_incidents').doc(reportId);
    final profile = _incidentProfile(reportId);
    final status = resolved ? 'closed' : 'inProgress';

    return _firestore.runTransaction<void>((transaction) async {
      final published = (await transaction.get(profile)).exists;
      final markerSnapshot = resolved ? await transaction.get(marker) : null;

      transaction.update(report, {
        'status': status,
        'citizenReviewNote': resolved ? '' : note.trim(),
        'citizenReviewedAt': FieldValue.serverTimestamp(),
      });
      if (markerSnapshot?.data()?['isOpen'] == true) {
        transaction.update(marker, {'isOpen': false});
      }
      _writeIncidentStatus(transaction, profile, published, status);
    });
  }

  Future<List<({String id, double meters, int count})>> findNearbyIncidents({
    required String category,
    required double latitude,
    required double longitude,
  }) async {
    final snapshot = await _firestore
        .collection('public_incidents')
        .where('category', isEqualTo: category)
        .where('isOpen', isEqualTo: true)
        .get();

    final matches = <({String id, double meters, int count})>[];
    for (final document in snapshot.docs) {
      final data = document.data();
      final location = data['location'];
      if (location is! GeoPoint) continue;

      final meters = Geolocator.distanceBetween(
        latitude,
        longitude,
        location.latitude,
        location.longitude,
      );
      if (meters <= 200) {
        matches.add((
          id: document.id,
          meters: meters,
          count: (data['confirmationCount'] as int?) ?? 0,
        ));
      }
    }

    matches.sort((first, second) => first.meters.compareTo(second.meters));
    return matches.take(3).toList();
  }

  /// Ids de los reportes del usuario. Usa la caché si no hay conexión.
  Future<Set<String>> myReportIds(String userId) async {
    final snapshot = await _firestore
        .collection('reports')
        .where('ownerId', isEqualTo: userId)
        .get();
    return {for (final document in snapshot.docs) document.id};
  }

  /// Las incidencias públicas usan el mismo id que el reporte que las originó.
  Future<bool> isMyReport(String reportId, String userId) async =>
      (await myReportIds(userId)).contains(reportId);

  /// Busca un reporte abierto del mismo usuario, con la misma categoría y a
  /// menos de [duplicateRadiusMeters]. Devuelve su id o `null`.
  Future<String?> findMyOpenDuplicate({
    required String userId,
    required String category,
    required double latitude,
    required double longitude,
    String? ignoreReportId,
  }) async {
    final snapshot = await _firestore
        .collection('reports')
        .where('ownerId', isEqualTo: userId)
        .where('category', isEqualTo: category)
        .get();

    for (final document in snapshot.docs) {
      if (document.id == ignoreReportId) continue;
      final data = document.data();
      if (finishedStatuses.contains(data['status'])) continue;
      final location = data['location'];
      if (location is! GeoPoint) continue;

      final meters = Geolocator.distanceBetween(
        latitude,
        longitude,
        location.latitude,
        location.longitude,
      );
      if (meters <= duplicateRadiusMeters) return document.id;
    }
    return null;
  }

  /// El ciudadano corrige un reporte rechazado y lo vuelve a enviar a
  /// revisión. El motivo del rechazo anterior se conserva en el historial.
  Future<void> resubmitReport({
    required String reportId,
    required String category,
    required String description,
    required double latitude,
    required double longitude,
    Uint8List? newPhoto,
  }) {
    final report = _firestore.collection('reports').doc(reportId);
    final photo = report.collection('evidences').doc('initial');

    return _firestore.runTransaction<void>((transaction) async {
      final data = (await transaction.get(report)).data();
      if (data == null || data['status'] != 'rejected') {
        throw StateError('Solo se pueden corregir reportes rechazados.');
      }

      transaction.update(report, {
        'category': category,
        'description': description.trim(),
        'location': GeoPoint(latitude, longitude),
        'status': 'received',
        'resubmittedAt': FieldValue.serverTimestamp(),
        'resubmitCount': FieldValue.increment(1),
        'previousRejections': FieldValue.arrayUnion([
          {
            'note': data['reviewNote'] ?? '',
            'at': data['reviewedAt'] ?? Timestamp.now(),
          },
        ]),
      });

      if (newPhoto != null) {
        transaction.update(photo, {
          'photo': Blob(newPhoto),
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  Future<bool> confirmAffected({
    required String incidentId,
    required String userId,
  }) async {
    if (await isMyReport(incidentId, userId)) {
      throw const OwnReportException();
    }

    final incident = _firestore.collection('public_incidents').doc(incidentId);
    final confirmation = incident.collection('confirmations').doc(userId);

    return await _firestore.runTransaction<bool>((transaction) async {
      final existing = await transaction.get(confirmation);
      if (existing.exists) return false;

      final marker = await transaction.get(incident);
      if (marker.data()?['isOpen'] != true) {
        throw StateError('La incidencia ya está cerrada.');
      }

      transaction.set(confirmation, {
        'createdAt': FieldValue.serverTimestamp(),
      });
      transaction.update(incident, {
        'confirmationCount': FieldValue.increment(1),
      });
      return true;
    });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchNotificationReads(
    String userId,
  ) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('notificationReads')
        .snapshots();
  }

  Future<void> markNotificationRead({
    required String userId,
    required String reportId,
    required Timestamp seenAt,
  }) {
    final receipt = _firestore
        .collection('users')
        .doc(userId)
        .collection('notificationReads')
        .doc(reportId);

    return _firestore.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(receipt);
      final previous = snapshot.data()?['seenAt'] as Timestamp?;

      if (previous == null || previous.compareTo(seenAt) < 0) {
        transaction.set(receipt, {'seenAt': seenAt});
      }
    });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchMyReports(String userId) {
    return _firestore
        .collection('reports')
        .where('ownerId', isEqualTo: userId)
        .snapshots(includeMetadataChanges: true);
  }
}

/// Se lanza al intentar confirmar «También me afecta» en un reporte propio.
class OwnReportException implements Exception {
  const OwnReportException();

  @override
  String toString() => 'No puedes apoyar tu propio reporte.';
}
