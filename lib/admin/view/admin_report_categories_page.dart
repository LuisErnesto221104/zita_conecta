import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:zita_conecta/reports/report_category_catalog.dart';

class AdminReportCategoriesPage extends StatefulWidget {
  const AdminReportCategoriesPage({super.key, this.catalog});

  final ReportCategoryCatalog? catalog;

  @override
  State<AdminReportCategoriesPage> createState() =>
      _AdminReportCategoriesPageState();
}

class _AdminReportCategoriesPageState extends State<AdminReportCategoriesPage> {
  late final _catalog = widget.catalog ?? ReportCategoryCatalog();
  late final _categories = _catalog.watchAll();
  bool _saving = false;

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _run(Future<void> Function() action, String done) async {
    setState(() => _saving = true);
    try {
      await action();
      if (mounted) _message(done);
    } on FirebaseException {
      if (mounted) _message('No se pudo guardar el catálogo.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _edit(
    List<ReportCategory> existing, {
    ReportCategory? category,
  }) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _CategoryDialog(
        initial: category?.name ?? '',
        taken: {
          for (final item in existing)
            if (item.id != category?.id) item.name.toLowerCase(),
        },
      ),
    );
    if (!mounted || name == null || name == category?.name) return;

    await _run(
      () => category == null
          ? _catalog.add(name)
          : _catalog.rename(category.id, name),
      category == null ? 'Categoría agregada.' : 'Categoría actualizada.',
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Catálogo de categorías')),
    body: StreamBuilder(
      stream: _categories,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('No se pudo consultar el catálogo.'));
        }
        final categories = snapshot.data;
        if (categories == null) {
          return const Center(child: CircularProgressIndicator());
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_saving) const LinearProgressIndicator(),
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'Las categorías activas aparecen al crear un reporte y en el '
                'mapa. Desactivar una categoría no cambia los reportes que ya '
                'la usan.',
              ),
            ),
            if (categories.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Todavía no hay un catálogo guardado. La app usa las '
                        'categorías iniciales:',
                      ),
                      const SizedBox(height: 8),
                      Text(defaultReportCategories.join(' · ')),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: _saving
                            ? null
                            : () => _run(
                                _catalog.seedDefaults,
                                'Catálogo inicial guardado.',
                              ),
                        icon: const Icon(Icons.playlist_add),
                        label: const Text('Guardar categorías iniciales'),
                      ),
                    ],
                  ),
                ),
              ),
            for (final category in categories)
              Card(
                child: ListTile(
                  title: Text(
                    category.name,
                    style: category.active
                        ? null
                        : const TextStyle(color: Colors.black45),
                  ),
                  subtitle: Text(category.active ? 'Activa' : 'Desactivada'),
                  leading: Switch(
                    value: category.active,
                    onChanged: _saving
                        ? null
                        : (active) => _run(
                            () =>
                                _catalog.setActive(category.id, active: active),
                            active
                                ? 'Categoría activada.'
                                : 'Categoría desactivada.',
                          ),
                  ),
                  trailing: IconButton(
                    tooltip: 'Editar ${category.name}',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: _saving
                        ? null
                        : () => _edit(categories, category: category),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _saving ? null : () => _edit(categories),
              icon: const Icon(Icons.add),
              label: const Text('Agregar categoría'),
            ),
          ],
        );
      },
    ),
  );
}

class _CategoryDialog extends StatefulWidget {
  const _CategoryDialog({required this.initial, required this.taken});

  final String initial;
  final Set<String> taken;

  @override
  State<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<_CategoryDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    if (_form.currentState!.validate()) {
      Navigator.pop(context, _name.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(
      widget.initial.isEmpty ? 'Nueva categoría' : 'Editar categoría',
    ),
    content: Form(
      key: _form,
      child: TextFormField(
        controller: _name,
        autofocus: true,
        maxLength: 60,
        decoration: const InputDecoration(labelText: 'Nombre'),
        validator: (value) {
          final name = value?.trim() ?? '';
          if (name.length < 2) return 'Escribe al menos 2 caracteres.';
          if (widget.taken.contains(name.toLowerCase())) {
            return 'Ya existe una categoría con ese nombre.';
          }
          return null;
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
