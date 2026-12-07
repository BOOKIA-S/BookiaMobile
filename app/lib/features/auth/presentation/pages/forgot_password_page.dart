import 'package:bookia_mobile/app/router.dart';
import 'package:bookia_mobile/app/theme/app_spacing.dart';
import 'package:bookia_mobile/core/error/failure.dart';
import 'package:bookia_mobile/features/auth/domain/usecases/request_password_reset.dart';
import 'package:bookia_mobile/features/auth/presentation/controllers/forgot_password_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// "¿Olvidaste tu contraseña?", opened from the login screen. Asks for the
/// account email; the link of the email opens the web to set the new password.
class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({super.key, this.initialEmail});

  /// Email already typed on the login screen, if any.
  final String? initialEmail;

  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail ?? '');

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _submit() {
    if (ref.read(forgotPasswordControllerProvider).isLoading ||
        !_form.currentState!.validate()) {
      return;
    }
    ref.read(forgotPasswordControllerProvider.notifier).submit(_email.text);
  }

  static String _messageFor(Object? error) => switch (error) {
    RateLimitFailure() =>
      'Ya pediste varios enlaces. Espera unos 15 minutos y revisa tu correo, '
          'también en spam.',
    ValidationFailure() => 'Escribe un correo válido.',
    NetworkFailure(:final message) => message,
    _ => 'No pudimos enviar el enlace. Intenta de nuevo.',
  };

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.auth);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(forgotPasswordControllerProvider);
    final sentTo = state.asData?.value;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Recuperar contraseña')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Recupera tu contraseña',
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Escribe el correo de tu cuenta y te enviaremos un enlace '
                    'para elegir una nueva.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  if (sentTo != null)
                    _SentNotice(
                      email: sentTo,
                      onOtherEmail: ref
                          .read(forgotPasswordControllerProvider.notifier)
                          .reset,
                    )
                  else
                    _buildForm(theme, state),
                  const SizedBox(height: AppSpacing.lg),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '¿Ya la recordaste?',
                        style: theme.textTheme.bodyMedium,
                      ),
                      TextButton(
                        onPressed: _back,
                        child: const Text('Inicia sesión'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForm(ThemeData theme, AsyncValue<String?> state) => Form(
    key: _form,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: _email,
          decoration: const InputDecoration(labelText: 'Correo electrónico'),
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          textInputAction: TextInputAction.send,
          onFieldSubmitted: (_) => _submit(),
          validator: (value) =>
              RequestPasswordReset.isValidEmail((value ?? '').trim())
              ? null
              : 'Escribe un correo válido',
        ),
        if (state.hasError && !state.isLoading) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            _messageFor(state.error),
            style: TextStyle(color: theme.colorScheme.error),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        FilledButton(
          onPressed: state.isLoading ? null : _submit,
          child: Text(state.isLoading ? 'Enviando…' : 'Enviar enlace'),
        ),
      ],
    ),
  );
}

class _SentNotice extends StatelessWidget {
  const _SentNotice({required this.email, required this.onOtherEmail});

  final String email;
  final VoidCallback onOtherEmail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      liveRegion: true,
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.mark_email_read_outlined, size: 40),
              const SizedBox(height: AppSpacing.md),
              Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(text: 'Si '),
                    TextSpan(
                      text: email,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const TextSpan(
                      text:
                          ' tiene una cuenta en BOOKIA, en unos minutos te '
                          'llegará un correo con el enlace.',
                    ),
                  ],
                ),
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'El enlace vence en 30 minutos y sirve una sola vez. Ábrelo '
                'en tu teléfono o computadora para elegir la contraseña nueva '
                'y luego inicia sesión aquí. Si no lo ves, revisa la carpeta '
                'de spam o correo no deseado.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: onOtherEmail,
                child: const Text('Usar otro correo'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
