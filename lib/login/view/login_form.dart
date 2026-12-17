import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:formz/formz.dart';
import 'package:zita_conecta/login/cubit/login_cubit.dart';
import 'package:zita_conecta/login/view/password_reset_dialog.dart';
import 'package:zita_conecta/sign_up/sign_up.dart';

class LoginForm extends StatefulWidget {
  const LoginForm({super.key});

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  bool _obscurePassword = true;

  void _submit(LoginState state) {
    if (!state.isValid || state.status.isInProgress) return;
    FocusScope.of(context).unfocus();
    context.read<LoginCubit>().logInWithCredentials();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return BlocConsumer<LoginCubit, LoginState>(
      listener: (context, state) {
        if (!state.status.isFailure) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(state.errorMessage ?? 'No se pudo iniciar sesión.'),
            ),
          );
      },
      builder: (context, state) {
        final busy = state.status.isInProgress;

        return Center(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: colors.primary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.location_city_rounded,
                          color: colors.onPrimary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'ZitaConecta',
                          style: text.headlineMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Reporta y consulta incidencias urbanas en Zitácuaro.',
                    style: text.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: AutofillGroup(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextField(
                              key: const Key('loginForm_emailInput_textField'),
                              enabled: !busy,
                              onChanged: context
                                  .read<LoginCubit>()
                                  .emailChanged,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [
                                AutofillHints.username,
                                AutofillHints.email,
                              ],
                              decoration: InputDecoration(
                                labelText: 'Correo electrónico',
                                prefixIcon: const Icon(
                                  Icons.mail_outline,
                                  size: 20,
                                ),
                                errorText: state.email.displayError != null
                                    ? 'Ingresa un correo válido.'
                                    : null,
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextField(
                              key: const Key(
                                'loginForm_passwordInput_textField',
                              ),
                              enabled: !busy,
                              onChanged: context
                                  .read<LoginCubit>()
                                  .passwordChanged,
                              onSubmitted: (_) {
                                _submit(context.read<LoginCubit>().state);
                              },
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.done,
                              autofillHints: const [AutofillHints.password],
                              decoration: InputDecoration(
                                labelText: 'Contraseña',
                                prefixIcon: const Icon(
                                  Icons.lock_outline,
                                  size: 20,
                                ),
                                errorText: state.password.displayError != null
                                    ? 'Revisa el formato de la contraseña.'
                                    : null,
                                suffixIcon: IconButton(
                                  tooltip: _obscurePassword
                                      ? 'Mostrar contraseña'
                                      : 'Ocultar contraseña',
                                  onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  ),
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: busy
                                    ? null
                                    : () => showDialog<void>(
                                        context: context,
                                        builder: (_) => PasswordResetDialog(
                                          initialEmail: state.email.value,
                                        ),
                                      ),
                                child: Text(
                                  'Olvidé mi contraseña',
                                  style: text.bodySmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            FilledButton(
                              key: const Key('loginForm_continue_raisedButton'),
                              onPressed: busy || !state.isValid
                                  ? null
                                  : () => _submit(state),
                              child: const Text('Iniciar sesión'),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              key: const Key(
                                'loginForm_googleLogin_raisedButton',
                              ),
                              onPressed: busy
                                  ? null
                                  : () => context
                                        .read<LoginCubit>()
                                        .logInWithGoogle(),
                              icon: const FaIcon(
                                FontAwesomeIcons.google,
                                size: 15,
                              ),
                              label: const Text('Continuar con Google'),
                            ),
                            if (busy) ...[
                              const SizedBox(height: 12),
                              const LinearProgressIndicator(),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: TextButton(
                      key: const Key('loginForm_createAccount_flatButton'),
                      onPressed: busy
                          ? null
                          : () => Navigator.of(
                              context,
                            ).push<void>(SignUpPage.route()),
                      child: const Text('Crear una cuenta'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
