import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AccountProfilePage extends StatefulWidget {
  const AccountProfilePage({super.key});

  @override
  State<AccountProfilePage> createState() => _AccountProfilePageState();
}

class _AccountProfilePageState extends State<AccountProfilePage> {
  bool _working = false;

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _run(Future<void> Function() action) async {
    if (_working) return;
    setState(() => _working = true);
    try {
      await action();
    } on FirebaseAuthException catch (error) {
      if (mounted) {
        _message(
          error.code == 'too-many-requests'
              ? 'Espera unos minutos e inténtalo de nuevo.'
              : 'No se pudo completar la acción. Revisa tu conexión.',
        );
      }
    } on FirebaseException {
      if (mounted) _message('No se pudo guardar. Revisa tu conexión.');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _editName(User user) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _NameDialog(initial: user.displayName ?? ''),
    );
    if (name == null || name == user.displayName) return;

    await _run(() async {
      await user.updateDisplayName(name);
      await FirebaseFirestore.instance.collection('users').doc(user.uid).update(
        {'name': name},
      );
      await user.reload();
      if (mounted) _message('Nombre actualizado.');
    });
  }

  Future<void> _sendVerification(User user) => _run(() async {
    await user.sendEmailVerification();
    if (mounted) {
      _message('Te enviamos un correo. Abre el enlace y vuelve aquí.');
    }
  });

  Future<void> _checkVerification(User user) => _run(() async {
    await user.reload();
    final verified = FirebaseAuth.instance.currentUser?.emailVerified == true;
    if (mounted) {
      _message(
        verified
            ? 'Correo verificado.'
            : 'Todavía no se verifica. Revisa tu bandeja y el spam.',
      );
    }
  });

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final email = user?.email;
    final usesPassword =
        user != null &&
        user.providerData.any((provider) => provider.providerId == 'password');
    final canChangePassword = usesPassword && email != null;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Mi perfil')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_working) const LinearProgressIndicator(),
          if (user != null)
            Card(
              child: ListTile(
                leading: const Icon(Icons.badge_outlined),
                title: const Text('Nombre'),
                subtitle: Text(
                  (user.displayName ?? '').trim().isEmpty
                      ? 'Sin nombre'
                      : user.displayName!,
                ),
                trailing: const Icon(Icons.edit_outlined),
                onTap: _working ? null : () => _editName(user),
              ),
            ),
          if (email != null)
            Card(
              child: ListTile(
                leading: const Icon(Icons.person_outline),
                title: const Text('Correo electrónico'),
                subtitle: Text(email),
                trailing: user!.emailVerified
                    ? Tooltip(
                        message: 'Correo verificado',
                        child: Icon(Icons.verified, color: colors.secondary),
                      )
                    : null,
              ),
            ),
          if (user != null && usesPassword && !user.emailVerified)
            Card(
              color: const Color(0xFFFFFBEB),
              shape: RoundedRectangleBorder(
                side: const BorderSide(color: Color(0xFFFDE68A)),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Tu correo no está verificado',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Verificarlo nos ayuda a confirmar que los reportes '
                      'vienen de personas reales.',
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.tonal(
                          onPressed: _working
                              ? null
                              : () => _sendVerification(user),
                          child: const Text('Enviar correo de verificación'),
                        ),
                        TextButton(
                          onPressed: _working
                              ? null
                              : () => _checkVerification(user),
                          child: const Text('Ya lo verifiqué'),
                        ),
                      ],
                    ),
                  ],
                ),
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

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.initial});

  final String initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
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
    title: const Text('Tu nombre'),
    content: Form(
      key: _form,
      child: TextFormField(
        controller: _name,
        autofocus: true,
        maxLength: 100,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(
          labelText: 'Nombre',
          helperText: 'Lo ve el personal municipal en los comentarios.',
        ),
        validator: (value) => (value?.trim().length ?? 0) < 2
            ? 'Escribe al menos 2 caracteres.'
            : null,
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
