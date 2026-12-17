import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zita_conecta/reports/comment_reads.dart';

void main() {
  final earlier = Timestamp.fromMillisecondsSinceEpoch(1000);
  final seen = Timestamp.fromMillisecondsSinceEpoch(2000);
  final later = Timestamp.fromMillisecondsSinceEpoch(3000);

  final comments = [
    {'authorId': 'staff', 'createdAt': earlier},
    {'authorId': 'staff', 'createdAt': later},
    {'authorId': 'yo', 'createdAt': later},
    {'authorId': 'staff', 'createdAt': null},
  ];

  test('sin marca de lectura cuenta todos los comentarios ajenos', () {
    expect(countUnreadComments(comments: comments, viewerId: 'yo'), 2);
  });

  test('cuenta solo los posteriores a la última lectura', () {
    expect(
      countUnreadComments(comments: comments, viewerId: 'yo', seenAt: seen),
      1,
    );
  });

  test('los comentarios propios y los no enviados no cuentan', () {
    expect(
      countUnreadComments(
        comments: [
          {'authorId': 'yo', 'createdAt': later},
          {'authorId': 'staff', 'createdAt': null},
        ],
        viewerId: 'yo',
      ),
      0,
    );
  });
}
