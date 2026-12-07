import 'package:bookia_mobile/app/router.dart';
import 'package:bookia_mobile/core/session/session_providers.dart';
import 'package:bookia_mobile/core/session/session_status.dart';
import 'package:bookia_mobile/features/staff/domain/entities/staff_profile.dart';
import 'package:bookia_mobile/features/staff/domain/repositories/staff_repository.dart';
import 'package:bookia_mobile/features/staff/presentation/providers.dart';
import 'package:bookia_mobile/features/staff/presentation/widgets/qr_camera_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/fakes.dart';

class _MockStaffRepository extends Mock implements StaffRepository {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockStaffRepository staff;
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    staff = _MockStaffRepository();
    when(() => staff.getProfile()).thenAnswer(
      (_) async => const StaffProfile(
        name: 'Karol',
        role: 'admin',
        mustChangePassword: false,
      ),
    );
    when(() => staff.listReservations()).thenAnswer((_) async => const []);
  });

  test('the panel and every screen below it are staff paths', () {
    expect(AppRoutes.isStaffPath('/staff'), isTrue);
    expect(AppRoutes.isStaffPath('/staff/pickup'), isTrue);
    expect(AppRoutes.isStaffPath('/staff/offers/o1'), isTrue);
    expect(AppRoutes.isStaffPath('/stores'), isFalse);
    expect(AppRoutes.isStaffPath('/staffing'), isFalse);
  });

  test('the locations of the staff screens', () {
    expect(AppRoutes.staffOffer('o1'), '/staff/offers/o1');
    expect(AppRoutes.staffPickup, '/staff/pickup');
  });

  Future<GoRouter> pumpAt(
    WidgetTester tester,
    String location, {
    required SessionStatus session,
  }) async {
    final notifier = ValueNotifier<SessionStatus>(session);
    addTearDown(notifier.dispose);
    final container = ProviderContainer(
      overrides: [
        ...offlineOverrides(),
        staffRepositoryProvider.overrideWithValue(staff),
        qrCameraViewProvider.overrideWithValue((_) => const SizedBox()),
      ],
    );
    addTearDown(container.dispose);
    container.read(currentSessionProvider.notifier).set(session);
    final router = createRouter(
      initialLocation: location,
      session: () => notifier.value,
      refreshListenable: notifier,
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  for (final location in [AppRoutes.staffPickup, AppRoutes.staffOffer('o1')]) {
    testWidgets('a guest cannot open $location', (tester) async {
      final router = await pumpAt(
        tester,
        location,
        session: const GuestSession(),
      );

      expect(router.state.uri.path, AppRoutes.auth);
    });

    testWidgets('a reader cannot open $location', (tester) async {
      final router = await pumpAt(
        tester,
        location,
        session: const SignedInSession(name: 'Ana', role: 'reader'),
      );

      expect(router.state.uri.path, AppRoutes.home);
    });
  }

  testWidgets('a store owner opens the pickup scanner', (tester) async {
    final router = await pumpAt(
      tester,
      AppRoutes.staffPickup,
      session: const SignedInSession(name: 'Karol', role: 'store_owner'),
    );

    expect(router.state.uri.path, AppRoutes.staffPickup);
    expect(find.text('Escanear QR de entrega'), findsOneWidget);
  });

  testWidgets('an admin opens the offer editor', (tester) async {
    final router = await pumpAt(
      tester,
      AppRoutes.staffOffer('o1'),
      session: const SignedInSession(name: 'Karol', role: 'admin'),
    );

    expect(router.state.uri.path, AppRoutes.staffOffer('o1'));
    expect(find.text('Editar oferta'), findsOneWidget);
  });
}
