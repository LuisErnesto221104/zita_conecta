import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:zita_conecta/reports/report_status_catalog.dart';

class AdminReportStatusesPage extends StatefulWidget {
  const AdminReportStatusesPage({super.key});

  @override
  State<AdminReportStatusesPage> createState() =>
      _AdminReportStatusesPageState();
}

class _AdminReportStatusesPageState extends State<AdminReportStatusesPage> {
  final _catalog = ReportStatusCatalog();
  late final _labels = _catalog.watchLabels();
  bool _saving = false;

  Future<void> _edit(String key, String label) async {
    final updated = await showDialog<String>(
      context: context,
      builder: (_) => _StatusLabelDialog(
        label: label,
        original: reportStatusDefaults[key]!,
      ),
    );
    if (!mounted || updated == null || updated == label) return;

    setState(() => _saving = true);
    try {
      await _catalog.saveLabel(key, updated);
      if (!mounted) return;
      _message('Estatus actualizado.');
    } on FirebaseException {
      if (mounted) _message('No se pudo guardar el nombre del estatus.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Catálogo de estatus')),
    body: StreamBuilder(
      stream: _labels,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('No se pudo consultar el catálogo.'));
        }
        final labels = snapshot.data;
        if (labels == null) {
          return const Center(child: CircularProgressIndicator());
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_saving) const LinearProgressIndicator(),
            for (final entry in reportStatusDefaults.entries)
              Card(
                child: ListTile(
                  title: Text(reportStatusLabel(entry.key, labels)),
                  subtitle: reportStatusLabel(entry.key, labels) == entry.value
                      ? null
                      : Text('Estatus del flujo: ${entry.value}'),
                  trailing: IconButton(
                    tooltip: 'Editar ${entry.value}',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: _saving
                        ? null
                        : () => _edit(
                            entry.key,
                            reportStatusLabel(entry.key, labels),
                          ),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}

class _StatusLabelDialog extends StatefulWidget {
  const _StatusLabelDialog({required this.label, required this.original});

  final String label;
  final String original;

  @override
  State<_StatusLabelDialog> createState() => _StatusLabelDialogState();
}

class _StatusLabelDialogState extends State<_StatusLabelDialog> {
  final _form = GlobalKey<FormState>();
  late final _label = TextEditingController(text: widget.label);

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  void _submit() {
    if (_form.currentState!.validate()) {
      Navigator.pop(context, _label.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text('Editar ${widget.original}'),
    content: Form(
      key: _form,
      child: TextFormField(
        controller: _label,
        maxLength: 40,
        decoration: const InputDecoration(labelText: 'Nombre para mostrar'),
        validator: (value) {
          final length = value?.trim().length ?? 0;
          return length >= 2 && length <= 40
              ? null
              : 'Escribe entre 2 y 40 caracteres.';
        },
        onFieldSubmitted: (_) => _submit(),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Guardar')),
    ],
  );
}
