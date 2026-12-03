import 'package:bookia_mobile/app/router.dart';
import 'package:bookia_mobile/app/theme/app_theme.dart';
import 'package:bookia_mobile/core/widgets/brand.dart';
import 'package:bookia_mobile/features/auth/presentation/providers.dart';
import 'package:bookia_mobile/features/auth/presentation/widgets/auth_brand.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../profile/profile_test_helpers.dart';
import 'auth_test_helpers.dart';

Future<void> _openSignIn(WidgetTester tester) async {
  FlutterSecureStorage.setMockInitialValues({});
  final router = createRouter(initialLocation: AppRoutes.auth);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        ...profileOverrides(),
      ],
      child: MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sign-in carries the BOOKIA logo, wordmark and greeting', (
    tester,
  ) async {
    await _openSignIn(tester);
    expect(find.byType(BookiaLogo), findsOneWidget);
    // One wordmark in the bar and one above the card.
    expect(find.byType(BookiaWordmark), findsNWidgets(2));
    expect(find.text('¡Hola de nuevo!'), findsOneWidget);
    expect(find.byType(AuthModeTabs), findsOneWidget);
  });

  testWidgets('the tabs switch between sign-in and a new reader account', (
    tester,
  ) async {
    await _openSignIn(tester);
    await tester.tap(find.text('Crear cuenta'));
    await tester.pumpAndSettle();
    expect(find.text('Crea tu cuenta de lector'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Nombre'), findsOneWidget);
    // Staff accounts are not created here.
    expect(find.text('Acceso staff'), findsNothing);

    await tester.tap(find.text('Iniciar sesión').first);
    await tester.pumpAndSettle();
    expect(find.text('¡Hola de nuevo!'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Nombre'), findsNothing);
  });

  testWidgets('staff access hides the tabs and can go back to readers', (
    tester,
  ) async {
    await _openSignIn(tester);
    await tester.ensureVisible(find.text('Acceso staff'));
    await tester.tap(find.text('Acceso staff'));
    await tester.pumpAndSettle();
    expect(find.text('Acceso para librerías'), findsOneWidget);
    expect(find.byType(AuthModeTabs), findsNothing);

    await tester.ensureVisible(find.text('Acceso para lectores'));
    await tester.tap(find.text('Acceso para lectores'));
    await tester.pumpAndSettle();
    expect(find.text('¡Hola de nuevo!'), findsOneWidget);
  });
}
