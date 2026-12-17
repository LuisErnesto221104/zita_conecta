import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:zita_conecta/reports/report_repository.dart';
import 'package:zita_conecta/reports/view/offline_status_banner.dart';
import 'package:zita_conecta/reports/view/report_location_card.dart';

class MyReportsPage extends StatefulWidget {
  const MyReportsPage({super.key, required this.userId});

  final String userId;

  @override
  State<MyReportsPage> createState() => _MyReportsPageState();
}

class _MyReportsPageState extends State<MyReportsPage> {
  late final Stream<QuerySnapshot<Map<String, dynamic>>> reports;

  @override
  void initState() {
    super.initState();

    reports = ReportRepository().watchMyReports(widget.userId);
  }

  Future<void> _reviewResolution(String reportId, String evidenceId) async {
    final repository = ReportRepository();
    final photo = repository.getRepairPhoto(reportId, evidenceId);
    var note = '';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('¿Se solucionó el problema?'),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FutureBuilder(
                future: photo,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Text(
                      'No se pudo cargar la foto de reparación.',
                    );
                  }
                  final bytes = snapshot.data;
                  if (bytes == null) return const LinearProgressIndicator();

                  return Image.memory(bytes, height: 180, fit: BoxFit.contain);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                maxLength: 300,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Si el problema persiste, explica qué falta',
                ),
                onChanged: (value) => setDialogState(() => note = value),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: note.trim().isEmpty
                  ? null
                  : () => Navigator.pop(dialogContext, false),
              child: const Text('El problema persiste'),
            ),
            FutureBuilder(
              future: photo,
              builder: (context, snapshot) => FilledButton(
                onPressed: snapshot.hasData
                    ? () => Navigator.pop(dialogContext, true)
                    : null,
                child: const Text('Confirmar solución'),
              ),
            ),
          ],
        ),
      ),
    );

    if (confirmed == null || !mounted) return;

    try {
      await repository.confirmResolution(
        reportId: reportId,
        resolved: confirmed,
        note: note,
      );
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            confirmed ? 'Reporte cerrado.' : 'El reporte volvió a atención.',
          ),
        ),
      );
    } on FirebaseException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo guardar la decisión (${error.code}).'),
        ),
      );
    }
  }

  void _showLocation(Map<String, dynamic> report) {
    final location = report['location'];
    if (location is! GeoPoint) return;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${report['folio']} · ${report['category']}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              ReportLocationCard(
                latitude: location.latitude,
                longitude: location.longitude,
                title: 'Ubicación que reportaste',
                showDirections: false,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mis reportes')),
      bottomNavigationBar: SafeArea(
        child: OfflineStatusBanner(citizenId: widget.userId),
      ),

      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: reports,

        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Error al consultar los reportes'));
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final documents = snapshot.data!.docs.toList();

          documents.sort((a, b) {
            final first = a.data()['createdAt'] as Timestamp?;
            final second = b.data()['createdAt'] as Timestamp?;

            return (second?.millisecondsSinceEpoch ?? 0).compareTo(
              first?.millisecondsSinceEpoch ?? 0,
            );
          });

          if (documents.isEmpty) {
            return const Center(child: Text('Todavía no tienes reportes'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: documents.length,

            itemBuilder: (context, index) {
              final document = documents[index];
              final report = document.data();
              final pending = document.metadata.hasPendingWrites;

              return Card(
                child: ListTile(
                  leading: Icon(
                    Icons.assignment_outlined,
                    color: Theme.of(context).colorScheme.primary,
                  ),

                  title: Text(report['category'] as String),
                  onTap:
                      report['status'] == 'resolved' &&
                          report['repairEvidenceId'] is String
                      ? () => _reviewResolution(
                          documents[index].id,
                          report['repairEvidenceId'] as String,
                        )
                      : () => _showLocation(report),

                  subtitle: Text(
                    '${report['folio']}\n'
                    '${report['description']}',
                  ),

                  trailing: Text(
                    pending
                        ? 'Pendiente de envío'
                        : switch (report['status']) {
                            'received' => 'Recibido',
                            'channeled' => 'Canalizado',
                            'rejected' => 'Rechazado',
                            'assigned' => 'Asignado',
                            'inProgress' => 'En atención',
                            'pendingReview' => 'Pendiente de revisión',
                            'resolved' => 'Resuelto',
                            'closed' => 'Cerrado',
                            _ => report['status'].toString(),
                          },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
