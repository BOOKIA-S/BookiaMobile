import 'package:bookia_mobile/app/router.dart';
import 'package:bookia_mobile/app/theme/app_spacing.dart';
import 'package:bookia_mobile/core/error/failure.dart';
import 'package:bookia_mobile/core/widgets/brand.dart';
import 'package:bookia_mobile/features/auth/presentation/controllers/auth_controller.dart';
import 'package:bookia_mobile/features/auth/presentation/widgets/auth_brand.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class AuthPage extends ConsumerStatefulWidget {
  const AuthPage({super.key});

  @override
  ConsumerState<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends ConsumerState<AuthPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;
  bool _staff = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (ref.read(authControllerProvider).isLoading ||
        !_form.currentState!.validate()) {
      return;
    }
    final controller = ref.read(authControllerProvider.notifier);
    if (_register) {
      controller.register(
        _name.text.trim(),
        _email.text.trim(),
        _password.text,
      );
    } else {
      controller.login(_email.text.trim(), _password.text, staff: _staff);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authControllerProvider, (previous, next) {
      if (next.asData?.value != null &&
          GoRouterState.of(context).uri.path == AppRoutes.auth) {
        final role = next.asData!.value!.user.role;
        context.go(
          AppRoutes.isStaffRole(role)
              ? AppRoutes.staff
              : AppRoutes.afterAuth(
                  GoRouterState.of(context).uri.queryParameters['next'],
                ),
        );
      }
    });
    final session = ref.watch(authControllerProvider);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const BookiaWordmark(size: 24)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AuthBrandHeader(),
                  const SizedBox(height: AppSpacing.xl),
                  Card(
                    margin: EdgeInsets.zero,
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!_staff)
                          AuthModeTabs(
                            register: _register,
                            enabled: !session.isLoading,
                            onChanged: (value) =>
                                setState(() => _register = value),
                          ),
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          child: _buildForm(theme, session),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (!_register) _staffSwitch(theme, session.isLoading),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForm(ThemeData theme, AsyncValue<Object?> session) {
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _staff
                ? 'Acceso para librerías'
                : _register
                ? 'Crea tu cuenta de lector'
                : '¡Hola de nuevo!',
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            _staff
                ? 'Entra con la cuenta de tu tienda para entregar '
                      'apartados y cuidar tu catálogo.'
                : _register
                ? 'Aparta libros por 48 horas y guarda tus favoritos.'
                : 'Entra para apartar libros y ver tus favoritos. '
                      'Para buscar no necesitas cuenta.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.xl),
          if (_register) ...[
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Nombre'),
              textCapitalization: TextCapitalization.words,
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Escribe tu nombre'
                  : null,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          TextFormField(
            controller: _email,
            decoration: const InputDecoration(labelText: 'Correo electrónico'),
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            validator: (value) =>
                value == null ||
                    !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                        .hasMatch(value.trim())
                ? 'Escribe un correo válido'
                : null,
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: _password,
            decoration: const InputDecoration(labelText: 'Contraseña'),
            obscureText: true,
            autofillHints: [
              _register ? AutofillHints.newPassword : AutofillHints.password,
            ],
            validator: (value) => value == null || value.isEmpty
                ? 'Escribe tu contraseña'
                : _register && (value.length < 8 || value.length > 200)
                ? 'La contraseña debe tener entre 8 y 200 caracteres'
                : null,
          ),
          if (!_register)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: session.isLoading
                    ? null
                    : () => context.push(
                        AppRoutes.forgotPassword,
                        extra: _email.text.trim(),
                      ),
                child: const Text('¿Olvidaste tu contraseña?'),
              ),
            ),
          const SizedBox(height: AppSpacing.lg),
          if (session.isLoading)
            const Center(child: CircularProgressIndicator()),
          if (session.hasError && !session.isLoading)
            Text(switch (session.error) {
              UnauthorizedFailure() => 'Correo o contraseña incorrectos.',
              ConflictFailure() => 'Este correo ya está registrado.',
              RateLimitFailure() => 'Demasiados intentos. Espera unos minutos.',
              ForbiddenFailure() => 'Esta cuenta no tiene acceso staff.',
              _ => 'No pudimos completar el acceso. Intenta de nuevo.',
            }, style: TextStyle(color: theme.colorScheme.error)),
          const SizedBox(height: AppSpacing.sm),
          FilledButton(
            onPressed: session.isLoading ? null : _submit,
            child: Text(_register ? 'Crear cuenta' : 'Iniciar sesión'),
          ),
        ],
      ),
    );
  }

  Widget _staffSwitch(ThemeData theme, bool loading) => Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(
        _staff ? '¿Buscas libros?' : '¿Atiendes una librería?',
        style: theme.textTheme.bodyMedium,
      ),
      TextButton(
        onPressed: loading ? null : () => setState(() => _staff = !_staff),
        child: Text(_staff ? 'Acceso para lectores' : 'Acceso staff'),
      ),
    ],
  );
}
