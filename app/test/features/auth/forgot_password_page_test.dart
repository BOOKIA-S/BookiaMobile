import 'package:bookia_mobile/app/router.dart';
import 'package:bookia_mobile/core/error/failure.dart';
import 'package:bookia_mobile/features/auth/presentation/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../profile/profile_test_helpers.dart';
import 'auth_test_helpers.dart';

Future<void> _pumpApp(
  WidgetTester tester,
  FakeAuthRepository repository, {
  String initialLocation = AppRoutes.auth,
}) async {
  FlutterSecureStorage.setMockInitialValues({});
  final router = createRouter(initialLocation: initialLocation);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(repository),
        ...profileOverrides(),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

final _sendButton = find.widgetWithText(FilledButton, 'Enviar enlace');
final _emailField = find.widgetWithText(TextFormField, 'Correo electrónico');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('login links to the form with the typed email and goes back', (
    tester,
  ) async {
    final repository = FakeAuthRepository();
    await _pumpApp(tester, repository);
    await tester.enterText(_emailField, 'ana@bookia.mx');
    await _tapVisible(tester, find.text('¿Olvidaste tu contraseña?'));

    expect(find.text('Recupera tu contraseña'), findsOneWidget);
    expect(
      tester.widget<TextFormField>(_emailField).controller!.text,
      'ana@bookia.mx',
    );
    await _tapVisible(tester, find.text('Inicia sesión'));
    expect(find.text('¡Hola de nuevo!'), findsOneWidget);
    expect(repository.calls, 0);
  });

  testWidgets('the link is hidden while creating an account', (tester) async {
    await _pumpApp(tester, FakeAuthRepository());
    expect(find.text('¿Olvidaste tu contraseña?'), findsOneWidget);
    await tester.tap(find.text('Crear cuenta'));
    await tester.pumpAndSettle();
    expect(find.text('¿Olvidaste tu contraseña?'), findsNothing);
  });

  testWidgets('a malformed email is not sent', (tester) async {
    final repository = FakeAuthRepository();
    await _pumpApp(
      tester,
      repository,
      initialLocation: AppRoutes.forgotPassword,
    );
    await tester.enterText(_emailField, 'ana@');
    await _tapVisible(tester, _sendButton);
    expect(find.text('Escribe un correo válido'), findsOneWidget);
    expect(repository.calls, 0);
  });

  testWidgets('sending shows the generic notice and allows another email', (
    tester,
  ) async {
    final repository = FakeAuthRepository();
    await _pumpApp(
      tester,
      repository,
      initialLocation: AppRoutes.forgotPassword,
    );
    await tester.enterText(_emailField, ' ana@bookia.mx ');
    await _tapVisible(tester, _sendButton);

    expect(repository.action, 'forgot-password');
    expect(repository.resetEmail, 'ana@bookia.mx');
    expect(
      find.textContaining('tiene una cuenta en BOOKIA', findRichText: true),
      findsOneWidget,
    );
    expect(find.textContaining('vence en 30 minutos'), findsOneWidget);
    expect(_sendButton, findsNothing);

    await _tapVisible(tester, find.text('Usar otro correo'));
    expect(_sendButton, findsOneWidget);
  });

  testWidgets('too many requests shows the wait message', (tester) async {
    final repository = FakeAuthRepository()
      ..resetError = const RateLimitFailure();
    await _pumpApp(
      tester,
      repository,
      initialLocation: AppRoutes.forgotPassword,
    );
    await tester.enterText(_emailField, 'ana@bookia.mx');
    await _tapVisible(tester, _sendButton);
    expect(find.textContaining('Espera unos 15 minutos'), findsOneWidget);
    expect(_sendButton, findsOneWidget);
  });

  testWidgets('opened without history, Inicia sesión goes to login', (
    tester,
  ) async {
    await _pumpApp(
      tester,
      FakeAuthRepository(),
      initialLocation: AppRoutes.forgotPassword,
    );
    await _tapVisible(tester, find.text('Inicia sesión'));
    expect(find.text('¡Hola de nuevo!'), findsOneWidget);
  });
}
