import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AccountProfilePage extends StatelessWidget {
  const AccountProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final email = user?.email;
    final canChangePassword =
        user != null &&
        email != null &&
        user.providerData.any((provider) => provider.providerId == 'password');

    return Scaffold(
      appBar: AppBar(title: const Text('Mi perfil')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (user != null) _NameTile(user: user),
          if (email != null)
            Card(
              child: ListTile(
                leading: const Icon(Icons.person_outline),
                title: const Text('Correo electrónico'),
                subtitle: Text(email),
              ),
            ),
          if (canChangePassword)
            Card(
              child: ListTile(
                leading: const Icon(Icons.lock_outline),
                title: const Text('Cambiar contraseña'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        _ChangePasswordPage(userId: user.uid, email: email),
                  ),
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                user == null
                    ? 'Inicia sesión para administrar tu cuenta.'
                    : 'Administra la contraseña desde el proveedor con el que '
                          'inicias sesión.',
              ),
            ),
        ],
      ),
    );
  }
}

class _ChangePasswordPage extends StatefulWidget {
  const _ChangePasswordPage({required this.userId, required this.email});

  final String userId;
  final String email;

  @override
  State<_ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<_ChangePasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _currentPassword = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmation = TextEditingController();

  bool _saving = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _currentPassword.dispose();
    _newPassword.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;

    final auth = FirebaseAuth.instance;
    final user = auth.currentUser;
    if (user == null || user.uid != widget.userId) {
      setState(
        () => _error = 'Inicia sesión de nuevo para cambiar tu contraseña.',
      );
      return;
    }

    final currentPassword = _currentPassword.text;
    final newPassword = _newPassword.text;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(
          email: widget.email,
          password: currentPassword,
        ),
      );
      if (!mounted) return;
      if (auth.currentUser?.uid != widget.userId) {
        setState(() => _error = 'La sesión cambió. Vuelve a abrir tu perfil.');
        return;
      }

      await user.updatePassword(newPassword);
      if (!mounted) return;

      _currentPassword.clear();
      _newPassword.clear();
      _confirmation.clear();
      setState(() => _obscure = true);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Contraseña actualizada.')));
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = switch (error.code) {
          'wrong-password' ||
          'invalid-credential' ||
          'invalid-login-credentials' => 'La contraseña actual es incorrecta.',
          'weak-password' || 'password-does-not-meet-requirements' =>
            'La nueva contraseña no cumple los requisitos de seguridad.',
          'network-request-failed' =>
            'Revisa tu conexión e inténtalo de nuevo.',
          'too-many-requests' => 'Espera unos minutos e inténtalo de nuevo.',
          'requires-recent-login' || 'user-token-expired' || 'user-mismatch' =>
            'Inicia sesión de nuevo para cambiar tu contraseña.',
          _ => 'No se pudo cambiar la contraseña. Inténtalo de nuevo.',
        };
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _passwordField({
    required TextEditingController controller,
    required String label,
    required FormFieldValidator<String> validator,
    bool last = false,
  }) {
    return TextFormField(
      controller: controller,
      enabled: !_saving,
      obscureText: _obscure,
      autocorrect: false,
      enableSuggestions: false,
      textInputAction: last ? TextInputAction.done : TextInputAction.next,
      decoration: InputDecoration(labelText: label),
      validator: validator,
      onFieldSubmitted: last ? (_) => _save() : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(title: const Text('Cambiar contraseña')),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _passwordField(
                controller: _currentPassword,
                label: 'Contraseña actual',
                validator: (value) => value == null || value.isEmpty
                    ? 'Ingresa tu contraseña actual.'
                    : null,
              ),
              const SizedBox(height: 16),
              _passwordField(
                controller: _newPassword,
                label: 'Contraseña nueva',
                validator: (value) {
                  if (value == null || value.length < 6) {
                    return 'Escribe al menos 6 caracteres.';
                  }
                  if (value == _currentPassword.text) {
                    return 'Elige una contraseña distinta de la actual.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              _passwordField(
                controller: _confirmation,
                label: 'Confirma la contraseña nueva',
                validator: (value) => value == _newPassword.text
                    ? null
                    : 'Las contraseñas nuevas no coinciden.',
                last: true,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Mostrar contraseñas'),
                value: !_obscure,
                onChanged: _saving
                    ? null
                    : (visible) => setState(() => _obscure = !visible),
              ),
              if (_error case final message?)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    message,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Guardando…' : 'Guardar contraseña'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Muestra el nombre del usuario y permite cambiarlo.
class _NameTile extends StatefulWidget {
  const _NameTile({required this.user});

  final User user;

  @override
  State<_NameTile> createState() => _NameTileState();
}

class _NameTileState extends State<_NameTile> {
  late String _name = widget.user.displayName?.trim() ?? '';
  bool _saving = false;

  Future<void> _edit() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _NameDialog(initial: _name),
    );
    if (name == null || name == _name || !mounted) return;

    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      // El nombre vive en Firebase Auth y en el perfil de Firestore, que es
      // el que ven el administrador y los responsables.
      await widget.user.updateDisplayName(name);
      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.user.uid)
          .update({'name': name});
      if (!mounted) return;
      setState(() => _name = name);
      messenger.showSnackBar(
        const SnackBar(content: Text('Nombre actualizado.')),
      );
    } on FirebaseException catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('No se pudo guardar el nombre (${error.code}).'),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.badge_outlined),
        title: const Text('Nombre'),
        subtitle: Text(_name.isEmpty ? 'Sin nombre' : _name),
        trailing: _saving
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.edit_outlined),
        onTap: _saving ? null : _edit,
      ),
    );
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.initial});

  final String initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _controller = TextEditingController(text: widget.initial);
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (name.length < 2 || name.length > 60) {
      setState(() => _error = 'Escribe entre 2 y 60 caracteres.');
      return;
    }
    Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Cambiar nombre'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 60,
        textCapitalization: TextCapitalization.words,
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
