import 'package:bookia_mobile/app/di.dart';
import 'package:bookia_mobile/app/router.dart';
import 'package:bookia_mobile/app/theme/app_spacing.dart';
import 'package:bookia_mobile/core/error/failure.dart';
import 'package:bookia_mobile/features/profile/presentation/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Screen 15 → Eliminar mi cuenta. Explains what gets deleted and asks for
/// the password before calling `DELETE /auth/me` (Google Play requires that
/// an app with sign-up lets the user delete the account from the app).
class DeleteAccountPage extends ConsumerStatefulWidget {
  const DeleteAccountPage({super.key});

  @override
  ConsumerState<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends ConsumerState<DeleteAccountPage> {
  final _password = TextEditingController();
  bool _deleting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _password.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (_deleting || _password.text.isEmpty) return;
    setState(() {
      _deleting = true;
      _error = null;
    });
    try {
      await ref.read(deleteAccountProvider)(password: _password.text);
      await ref.read(forgetSessionProvider)();
      ref
        ..invalidate(profileProvider)
        ..invalidate(favoriteBooksProvider)
        ..invalidate(activeReservationsProvider);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      context.go(AppRoutes.home);
      messenger.showSnackBar(
        const SnackBar(content: Text('Tu cuenta se eliminó.')),
      );
    } on Failure catch (failure) {
      if (mounted) {
        setState(() {
          _error = messageForDeleteFailure(failure);
          _deleting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final error = theme.colorScheme.error;
    return Scaffold(
      appBar: AppBar(title: const Text('Eliminar mi cuenta')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          children: [
            Text('Esto no se puede deshacer.', style: text.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Text('Se borrarán:', style: text.bodyLarge),
            const SizedBox(height: AppSpacing.xs),
            for (final item in const [
              'tu nombre, tu correo y tu contraseña;',
              'tus favoritos y tus avisos de existencias;',
              'tus apartados. Los que siguen activos se cancelan y la '
                  'librería los libera.',
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('•  ', style: text.bodyLarge),
                    Expanded(child: Text(item, style: text.bodyLarge)),
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.lg),
            TextField(
              controller: _password,
              obscureText: true,
              autofillHints: const [AutofillHints.password],
              enabled: !_deleting,
              decoration: const InputDecoration(
                labelText: 'Escribe tu contraseña para confirmar',
              ),
              onSubmitted: (_) => _delete(),
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Semantics(
                liveRegion: true,
                child: Text(_error!, style: TextStyle(color: error)),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: error),
              onPressed: _password.text.isEmpty || _deleting ? null : _delete,
              child: Text(
                _deleting ? 'Eliminando…' : 'Eliminar mi cuenta para siempre',
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton(
              onPressed: _deleting ? null : () => context.pop(),
              child: const Text('Cancelar'),
            ),
            const SizedBox(height: AppSpacing.lg),
            TextButton(
              onPressed: () => context.push<void>(AppRoutes.profilePrivacy),
              child: const Text('Más detalles en el Aviso de privacidad'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Spanish text for a failed deletion; the API answers in English.
String messageForDeleteFailure(Failure failure) {
  final message = failure.message.toLowerCase();
  if (failure is ValidationFailure && message.contains('incorrect')) {
    return 'La contraseña no es correcta.';
  }
  if (failure is ValidationFailure && message.contains('required')) {
    return 'Escribe tu contraseña para confirmar.';
  }
  if (failure is ForbiddenFailure) {
    return 'Las cuentas de tienda las elimina un administrador.';
  }
  if (failure is UnauthorizedFailure) {
    return 'Tu sesión expiró. Inicia sesión de nuevo.';
  }
  return failure.message;
}
