import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:zita_conecta/reports/report_category_catalog.dart';

/// Catálogo de categorías: el administrador crea, renombra y elimina las
/// categorías que el ciudadano puede elegir al levantar un reporte.
class AdminReportCategoriesPage extends StatefulWidget {
  const AdminReportCategoriesPage({super.key});

  @override
  State<AdminReportCategoriesPage> createState() =>
      _AdminReportCategoriesPageState();
}

class _AdminReportCategoriesPageState extends State<AdminReportCategoriesPage> {
  final _catalog = ReportCategoryCatalog();
  late final _names = _catalog.watchNames();
  bool _saving = false;

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _run(Future<void> Function() action, String done) async {
    setState(() => _saving = true);
    try {
      await action();
      if (mounted) _message(done);
    } on StateError catch (error) {
      if (mounted) _message(error.message);
    } on FirebaseException catch (error) {
      if (mounted) _message('No se pudo guardar (${error.code}).');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _edit(List<String> current, {String? editing}) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _CategoryDialog(current: current, editing: editing),
    );
    if (name == null || name == editing) return;

    await _run(
      () => editing == null
          ? _catalog.add(current, name)
          : _catalog.rename(current, editing, name),
      editing == null ? 'Categoría agregada.' : 'Categoría actualizada.',
    );
  }

  Future<void> _delete(List<String> current, String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar categoría'),
        content: Text(
          '¿Eliminar «$name»?\n\nYa no aparecerá en los reportes nuevos. '
          'Los reportes que ya la tienen no cambian.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await _run(() => _catalog.delete(current, name), 'Categoría eliminada.');
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<String>>(
      stream: _names,
      builder: (context, snapshot) {
        final names = snapshot.data;
        return Scaffold(
          appBar: AppBar(title: const Text('Catálogo de categorías')),
          floatingActionButton: names == null
              ? null
              : FloatingActionButton.extended(
                  onPressed: _saving ? null : () => _edit(names),
                  icon: const Icon(Icons.add),
                  label: const Text('Nueva categoría'),
                ),
          body: switch (snapshot) {
            AsyncSnapshot(hasError: true) => const Center(
              child: Text('No se pudo cargar el catálogo.'),
            ),
            _ when names == null => const Center(
              child: CircularProgressIndicator(),
            ),
            _ => ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: [
                const Text(
                  'Estas son las categorías que el ciudadano puede elegir '
                  'al crear un reporte.',
                ),
                const SizedBox(height: 12),
                for (final name in names)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.label_outline),
                      title: Text(name),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Editar',
                            onPressed: _saving
                                ? null
                                : () => _edit(names, editing: name),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            tooltip: 'Eliminar',
                            onPressed: _saving || names.length <= 1
                                ? null
                                : () => _delete(names, name),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          },
        );
      },
    );
  }
}

class _CategoryDialog extends StatefulWidget {
  const _CategoryDialog({required this.current, this.editing});

  final List<String> current;
  final String? editing;

  @override
  State<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<_CategoryDialog> {
  late final _controller = TextEditingController(text: widget.editing ?? '');
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final error = validateCategoryName(
      _controller.text,
      widget.current,
      editing: widget.editing,
    );
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(context, _controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.editing == null ? 'Nueva categoría' : 'Editar categoría',
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 40,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(labelText: 'Nombre', errorText: _error),
        onSubmitted: (_) => _submit(),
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
}
