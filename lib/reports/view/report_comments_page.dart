import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:zita_conecta/reports/comment_reads.dart';
import 'package:zita_conecta/reports/report_repository.dart';
import 'package:zita_conecta/reports/report_folio.dart';

class MyReportCommentsPage extends StatefulWidget {
  const MyReportCommentsPage({super.key, required this.userId});

  final String userId;

  @override
  State<MyReportCommentsPage> createState() => _MyReportCommentsPageState();
}

class _MyReportCommentsPageState extends State<MyReportCommentsPage> {
  late final _reports = ReportRepository().watchMyReports(widget.userId);
  late final _reads = CommentReads().watchReads(widget.userId);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Comentarios de mis reportes')),
    body: StreamBuilder(
      stream: _reports,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text('No se pudieron consultar tus reportes.'),
          );
        }
        final reports = snapshot.data?.docs;
        if (reports == null) {
          return const Center(child: CircularProgressIndicator());
        }
        if (reports.isEmpty) {
          return const Center(child: Text('Aún no tienes reportes.'));
        }
        return StreamBuilder<Map<String, Timestamp>>(
          stream: _reads,
          builder: (context, readsSnapshot) {
            final reads = readsSnapshot.data ?? const <String, Timestamp>{};
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: reports.length,
              itemBuilder: (context, index) {
                final report = reports[index];
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.forum_outlined),
                    title: Text(
                      report.data()['category'] as String? ?? 'Reporte',
                    ),
                    subtitle: Text(reportFolio(report.id, report.data())),
                    trailing: readsSnapshot.hasData
                        ? _UnreadBadge(
                            key: ValueKey(report.id),
                            reportId: report.id,
                            userId: widget.userId,
                            seenAt: reads[report.id],
                          )
                        : const Icon(Icons.chevron_right),
                    onTap: () => ReportCommentsPage.open(context, report.id),
                  ),
                );
              },
            );
          },
        );
      },
    ),
  );
}

class _UnreadBadge extends StatefulWidget {
  const _UnreadBadge({
    super.key,
    required this.reportId,
    required this.userId,
    required this.seenAt,
  });

  final String reportId;
  final String userId;
  final Timestamp? seenAt;

  @override
  State<_UnreadBadge> createState() => _UnreadBadgeState();
}

class _UnreadBadgeState extends State<_UnreadBadge> {
  late Stream<int> _unread = _watch();

  Stream<int> _watch() => CommentReads().watchUnread(
    reportId: widget.reportId,
    userId: widget.userId,
    seenAt: widget.seenAt,
  );

  @override
  void didUpdateWidget(_UnreadBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.seenAt != widget.seenAt) _unread = _watch();
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<int>(
    stream: _unread,
    builder: (context, snapshot) {
      final unread = snapshot.data ?? 0;
      if (unread == 0) return const Icon(Icons.chevron_right);
      return Badge.count(
        count: unread,
        child: const Icon(Icons.mark_chat_unread_outlined),
      );
    },
  );
}

class ReportCommentsPage extends StatefulWidget {
  const ReportCommentsPage({super.key, required this.reportId});

  final String reportId;

  static Future<void> open(BuildContext context, String reportId) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ReportCommentsPage(reportId: reportId),
      ),
    );
  }

  @override
  State<ReportCommentsPage> createState() => _ReportCommentsPageState();
}

class _ReportCommentsPageState extends State<ReportCommentsPage> {
  final _text = TextEditingController();
  final _db = FirebaseFirestore.instance;
  late final _comments = _db
      .collection('reports')
      .doc(widget.reportId)
      .collection('comments');
  late Stream<QuerySnapshot<Map<String, dynamic>>> _stream = _watch(30);
  int _limit = 30;
  bool _sending = false;
  Timestamp? _markedSeen;

  void _markSeen(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null || docs.isEmpty) return;
    final latest = docs.first.data()['createdAt'];
    if (latest is! Timestamp) return;
    final marked = _markedSeen;
    if (marked != null && latest.compareTo(marked) <= 0) return;

    _markedSeen = latest;
    CommentReads()
        .markRead(userId: userId, reportId: widget.reportId, seenAt: latest)
        .catchError((Object _) {});
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> _watch(int limit) =>
      _comments.orderBy('createdAt', descending: true).limit(limit).snapshots();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _text.text.trim();
    final user = FirebaseAuth.instance.currentUser;
    if (_sending || text.isEmpty || user == null) return;

    setState(() => _sending = true);
    try {
      final profile = await _db.collection('users').doc(user.uid).get();
      final name = profile.data()?['name'];
      final role = profile.data()?['role'];
      await _comments.add({
        'authorId': user.uid,
        'authorName': name is String && name.length <= 100 ? name : '',
        'authorRole': role,
        'text': text,
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) _text.clear();
    } on FirebaseException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo enviar el comentario.')),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  String _role(Object? role) => switch (role) {
    'admin' => 'Administrador',
    'departmentHead' => 'Responsable de departamento',
    'municipalWorker' => 'Personal municipal',
    _ => 'Ciudadano',
  };

  String _date(BuildContext context, Object? timestamp) {
    if (timestamp is! Timestamp) return 'Enviando…';
    final date = timestamp.toDate().toLocal();
    final localizations = MaterialLocalizations.of(context);
    return '${localizations.formatShortDate(date)} · '
        '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(date))}';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Comentarios del reporte')),
    body: SafeArea(
      child: StreamBuilder(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('No se pudieron consultar los comentarios.'),
            );
          }
          final documents = snapshot.data?.docs;
          if (documents == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final viewerId = FirebaseAuth.instance.currentUser?.uid;
          _markSeen(documents);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Text(friendlyFolio(widget.reportId)),
              ),
              Expanded(
                child: documents.isEmpty
                    ? const Center(child: Text('Aún no hay comentarios.'))
                    : ListView.builder(
                        reverse: true,
                        padding: const EdgeInsets.all(12),
                        itemCount:
                            documents.length +
                            (documents.length == _limit ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == documents.length) {
                            return TextButton(
                              onPressed: () => setState(() {
                                _limit += 30;
                                _stream = _watch(_limit);
                              }),
                              child: const Text(
                                'Cargar comentarios anteriores',
                              ),
                            );
                          }
                          final comment = documents[index].data();
                          final name = (comment['authorName'] as String? ?? '')
                              .trim();
                          final role = _role(comment['authorRole']);
                          final isMine =
                              viewerId != null &&
                              comment['authorId'] == viewerId;
                          final author = isMine
                              ? 'Yo'
                              : (name.isEmpty ? role : '$name · $role');
                          return Card(
                            child: ListTile(
                              title: Text(author),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(comment['text'] as String),
                                  const SizedBox(height: 4),
                                  Text(
                                    _date(context, comment['createdAt']),
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 12, 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _text,
                        enabled: !_sending,
                        minLines: 1,
                        maxLines: 4,
                        maxLength: 500,
                        decoration: const InputDecoration(
                          labelText: 'Escribe un comentario',
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Enviar comentario',
                      onPressed: _sending ? null : _send,
                      icon: const Icon(Icons.send),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}
