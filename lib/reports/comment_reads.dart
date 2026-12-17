import 'package:cloud_firestore/cloud_firestore.dart';

/// Cuenta los comentarios que una persona todavía no lee.
///
/// Cuenta solo los comentarios de otras personas y posteriores a [seenAt].
int countUnreadComments({
  required Iterable<Map<String, dynamic>> comments,
  required String viewerId,
  Timestamp? seenAt,
}) {
  var unread = 0;
  for (final comment in comments) {
    if (comment['authorId'] == viewerId) continue;
    final createdAt = comment['createdAt'];
    if (createdAt is! Timestamp) continue;
    if (seenAt == null || createdAt.compareTo(seenAt) > 0) unread++;
  }
  return unread;
}

/// Marca de lectura de comentarios: users/{uid}/commentReads/{reportId}.
class CommentReads {
  CommentReads({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _reads(String userId) =>
      _firestore.collection('users').doc(userId).collection('commentReads');

  Stream<Map<String, Timestamp>> watchReads(String userId) =>
      _reads(userId).snapshots().map(
        (snapshot) => {
          for (final document in snapshot.docs)
            if (document.data()['seenAt'] case final Timestamp seenAt)
              document.id: seenAt,
        },
      );

  Stream<int> watchUnread({
    required String reportId,
    required String userId,
    Timestamp? seenAt,
  }) {
    Query<Map<String, dynamic>> query = _firestore
        .collection('reports')
        .doc(reportId)
        .collection('comments');
    if (seenAt != null) {
      query = query.where('createdAt', isGreaterThan: seenAt);
    }
    return query
        .limit(100)
        .snapshots()
        .map(
          (snapshot) => countUnreadComments(
            comments: snapshot.docs.map((document) => document.data()),
            viewerId: userId,
            seenAt: seenAt,
          ),
        );
  }

  Future<void> markRead({
    required String userId,
    required String reportId,
    required Timestamp seenAt,
  }) => _reads(
    userId,
  ).doc(reportId).set({'seenAt': seenAt}, SetOptions(merge: true));
}
