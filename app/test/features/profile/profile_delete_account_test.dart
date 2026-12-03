import 'dart:async';

import 'package:bookia_mobile/app/di.dart';
import 'package:bookia_mobile/core/error/failure.dart';
import 'package:bookia_mobile/core/session/session_providers.dart';
import 'package:bookia_mobile/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:bookia_mobile/features/profile/domain/usecases/delete_account.dart';
import 'package:bookia_mobile/features/profile/presentation/pages/delete_account_page.dart';
import 'package:bookia_mobile/features/profile/presentation/widgets/profile_body.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_http_adapter.dart';
import 'profile_test_helpers.dart';

Future<ProviderContainer> _pumpPage(
  WidgetTester tester, {
  FakeProfileRepository? repository,
  FakeSignOut? forget,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [
      ...profileOverrides(repository: repository),
      forgetSessionProvider.overrideWithValue((forget ?? FakeSignOut()).call),
    ],
  );
  addTearDown(container.dispose);
  container.read(currentSessionProvider.notifier).set(testSession());
  final router = GoRouter(
    initialLocation: '/profile',
    routes: [
      GoRoute(
        path: '/home',
        builder: (_, _) => const Scaffold(body: Text('Inicio')),
      ),
      GoRoute(
        path: '/profile',
        builder: (_, _) => const Text('Perfil'),
        routes: [
          GoRoute(
            path: 'delete-account',
            builder: (_, _) => const DeleteAccountPage(),
          ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  unawaited(router.push('/profile/delete-account'));
  await tester.pumpAndSettle();
  return container;
}

Finder get _deleteButton =>
    find.widgetWithText(FilledButton, 'Eliminar mi cuenta para siempre');

void main() {
  group('DeleteAccount', () {
    test('asks for the password before calling the API', () {
      final repository = FakeProfileRepository();
      expect(
        () => DeleteAccount(repository)(password: ''),
        throwsA(isA<ValidationFailure>()),
      );
      expect(repository.deleteCalls, 0);
    });

    test('sends the password to the repository', () async {
      final repository = FakeProfileRepository();
      await DeleteAccount(repository)(password: 'secreto123');
      expect(repository.deleteCalls, 1);
      expect(repository.deletedWith, 'secreto123');
    });
  });

  test('DELETE /auth/me carries the password in the body', () async {
    final adapter = FakeHttpAdapter(204, '');
    await ProfileRemoteDataSource(fakeApiClient(adapter))
        .deleteAccount('secreto123');
    expect(adapter.last!.method, 'DELETE');
    expect(adapter.last!.path, '/auth/me');
    expect(adapter.last!.data, {'password': 'secreto123'});
  });

  group('messageForDeleteFailure', () {
    test('translates the API messages to Spanish', () {
      expect(
        messageForDeleteFailure(
          const ValidationFailure('Password is incorrect'),
        ),
        'La contraseña no es correcta.',
      );
      expect(
        messageForDeleteFailure(
          const ValidationFailure('Password is required'),
        ),
        'Escribe tu contraseña para confirmar.',
      );
      expect(
        messageForDeleteFailure(const ForbiddenFailure()),
        'Las cuentas de tienda las elimina un administrador.',
      );
      expect(
        messageForDeleteFailure(const NetworkFailure()),
        'Revisa tu conexión a internet.',
      );
    });
  });

  testWidgets('asks for the password and deletes the account', (tester) async {
    final repository = FakeProfileRepository();
    final forget = FakeSignOut();
    await _pumpPage(tester, repository: repository, forget: forget);

    expect(find.textContaining('no se puede deshacer'), findsOneWidget);
    expect(find.textContaining('tus favoritos'), findsOneWidget);
    expect(tester.widget<FilledButton>(_deleteButton).onPressed, isNull);

    await tester.enterText(find.byType(TextField), 'secreto123');
    await tester.pump();
    await tester.tap(_deleteButton);
    await tester.pumpAndSettle();

    expect(repository.deletedWith, 'secreto123');
    expect(forget.calls, 1);
    expect(find.text('Inicio'), findsOneWidget);
    expect(find.text('Tu cuenta se eliminó.'), findsOneWidget);
  });

  testWidgets('shows a wrong password and keeps the account', (tester) async {
    final repository = FakeProfileRepository()
      ..onDelete = (_) =>
          Future.error(const ValidationFailure('Password is incorrect'));
    final forget = FakeSignOut();
    await _pumpPage(tester, repository: repository, forget: forget);

    await tester.enterText(find.byType(TextField), 'otra-clave');
    await tester.pump();
    await tester.tap(_deleteButton);
    await tester.pumpAndSettle();

    expect(find.text('La contraseña no es correcta.'), findsOneWidget);
    expect(forget.calls, 0);
    expect(find.byType(DeleteAccountPage), findsOneWidget);
  });

  testWidgets('can be cancelled', (tester) async {
    final repository = FakeProfileRepository();
    await _pumpPage(tester, repository: repository);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('Perfil'), findsOneWidget);
    expect(repository.deleteCalls, 0);
  });

  group('offers account deletion only to readers', () {
    Future<void> pumpBody(WidgetTester tester, String role) async {
      tester.view.physicalSize = const Size(1080, 4000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: profileOverrides(),
          child: MaterialApp(
            home: Scaffold(
              body: ProfileBody(
                user: testProfileUser(role: role),
                session: testSession(role: role),
                onEditName: () {},
                onPassword: () {},
                onPrivacy: () {},
                onStaff: () {},
                onLogout: () {},
                onDeleteAccount: () {},
                onRefresh: () async {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('a reader sees it', (tester) async {
      await pumpBody(tester, 'reader');
      expect(find.text('Eliminar mi cuenta'), findsOneWidget);
    });

    testWidgets('store staff and admins do not', (tester) async {
      await pumpBody(tester, 'store_owner');
      expect(find.text('Eliminar mi cuenta'), findsNothing);
      await pumpBody(tester, 'admin');
      expect(find.text('Eliminar mi cuenta'), findsNothing);
    });
  });
}
