import 'package:bookia_mobile/app/router.dart';
import 'package:bookia_mobile/core/error/failure.dart';
import 'package:bookia_mobile/features/reservations/domain/entities/reservation.dart';
import 'package:bookia_mobile/features/reservations/domain/entities/reservation_status.dart';
import 'package:bookia_mobile/features/staff/domain/entities/staff_profile.dart';
import 'package:bookia_mobile/features/staff/domain/repositories/staff_repository.dart';
import 'package:bookia_mobile/features/staff/presentation/pages/pickup_scan_page.dart';
import 'package:bookia_mobile/features/staff/presentation/pages/staff_panel_page.dart';
import 'package:bookia_mobile/features/staff/presentation/providers.dart';
import 'package:bookia_mobile/features/staff/presentation/widgets/qr_camera_view.dart';
import 'package:bookia_mobile/features/stores/domain/repositories/store_repository.dart';
import 'package:bookia_mobile/features/stores/presentation/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _MockStaffRepository extends Mock implements StaffRepository {}

class _MockStoreRepository extends Mock implements StoreRepository {}

const _admin = StaffProfile(
  name: 'Karol',
  role: 'admin',
  mustChangePassword: false,
);

Reservation reservation(
  String id, {
  ReservationStatus status = const Confirmed(),
}) => Reservation(
  id: id,
  offerId: 'o1',
  price: 75,
  quantity: 2,
  status: status,
  expiresAt: DateTime.utc(2026, 11, 30),
  createdAt: DateTime.now(),
  book: const ReservationBook(
    id: 'b1',
    title: 'Pedro Páramo',
    author: 'Juan Rulfo',
  ),
);

/// Stands in for the camera: tapping it "reads" [code].
Override fakeCamera(String code) => qrCameraViewProvider.overrideWithValue(
  (onCode) => Center(
    child: TextButton(
      onPressed: () => onCode(code),
      child: const Text('simular lectura'),
    ),
  ),
);

void main() {
  late _MockStaffRepository staff;
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    staff = _MockStaffRepository();
    when(() => staff.getProfile()).thenAnswer((_) async => _admin);
  });

  void desk(List<Reservation> list) =>
      when(() => staff.listReservations()).thenAnswer((_) async => list);

  /// Opens the panel and then the scanner from its button, reading [code].
  Future<void> openScanner(WidgetTester tester, {String code = 'r1'}) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const StaffPanelPage()),
        GoRoute(
          path: AppRoutes.staffPickup,
          builder: (_, _) => const PickupScanPage(),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          staffRepositoryProvider.overrideWithValue(staff),
          storeRepositoryProvider.overrideWithValue(_MockStoreRepository()),
          fakeCamera(code),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Escanear QR de entrega'));
    await tester.pumpAndSettle();
  }

  Future<void> scan(WidgetTester tester) async {
    await tester.tap(find.text('simular lectura'));
    await tester.pumpAndSettle();
  }

  testWidgets('the panel button opens the scanner', (tester) async {
    desk([reservation('r1')]);

    await openScanner(tester);

    expect(find.text('Apunta al código QR de la reserva'), findsOneWidget);
    expect(find.text('simular lectura'), findsOneWidget);
  });

  testWidgets('a reservation to hand over is shown before delivering', (
    tester,
  ) async {
    desk([reservation('r1')]);
    await openScanner(tester);

    await scan(tester);

    expect(find.text('Entregar reserva'), findsOneWidget);
    expect(find.text('Pedro Páramo'), findsOneWidget);
    expect(find.text('BK-R1'), findsOneWidget);
    expect(find.text(r'2 × $75.00 = $150.00'), findsOneWidget);
    verifyNever(() => staff.deliver(any()));
  });

  testWidgets('confirming marks it delivered and goes back to the panel', (
    tester,
  ) async {
    desk([reservation('r1')]);
    when(() => staff.deliver('r1'))
        .thenAnswer((_) async => reservation('r1', status: const Delivered()));
    await openScanner(tester);
    await scan(tester);

    await tester.tap(find.text('Marcar entregada'));
    await tester.pumpAndSettle();

    verify(() => staff.deliver('r1')).called(1);
    expect(find.text('Reserva entregada.'), findsOneWidget);
    expect(find.text('Panel de tienda'), findsOneWidget);
    expect(find.text('Escanear QR de entrega'), findsOneWidget);
  });

  testWidgets('cancelling the question delivers nothing', (tester) async {
    desk([reservation('r1')]);
    await openScanner(tester);
    await scan(tester);

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    verifyNever(() => staff.deliver(any()));
    expect(find.text('Entregar reserva'), findsNothing);
    expect(find.text('Apunta al código QR de la reserva'), findsOneWidget);
  });

  testWidgets('a code that is not of the desk is explained', (tester) async {
    desk([reservation('r1')]);
    await openScanner(tester, code: 'zzz');

    await scan(tester);

    expect(
      find.text('Este código no es de una reserva de tu tienda.'),
      findsOneWidget,
    );
    expect(find.text('Entregar reserva'), findsNothing);
  });

  final closed = <String, (ReservationStatus, String)>{
    'delivered': (const Delivered(), 'Esta reserva ya fue entregada.'),
    'cancelled': (const Cancelled(), 'Esta reserva está cancelada.'),
    'expired': (const Expired(), 'Esta reserva ya venció.'),
  };
  for (final MapEntry(key: name, value: (status, message)) in closed.entries) {
    testWidgets('a $name reservation says why it cannot be delivered', (
      tester,
    ) async {
      desk([reservation('r1', status: status)]);
      await openScanner(tester);

      await scan(tester);

      expect(find.text(message), findsOneWidget);
      expect(find.text('Entregar reserva'), findsNothing);
      verifyNever(() => staff.deliver(any()));
    });
  }

  testWidgets('a refusal of the API is shown and nothing changes', (
    tester,
  ) async {
    desk([reservation('r1')]);
    when(() => staff.deliver('r1')).thenAnswer(
      (_) => Future.error(const ConflictFailure('Esta reserva ya cambió.')),
    );
    await openScanner(tester);
    await scan(tester);

    await tester.tap(find.text('Marcar entregada'));
    await tester.pumpAndSettle();

    expect(find.text('Esta reserva ya cambió.'), findsOneWidget);
    expect(find.text('Apunta al código QR de la reserva'), findsNothing);
    expect(find.text('Reserva entregada.'), findsNothing);
  });

  testWidgets('without the panel loaded it asks to open it first', (
    tester,
  ) async {
    when(() => staff.getProfile())
        .thenAnswer((_) => Future.error(const NetworkFailure()));
    final router = GoRouter(
      initialLocation: AppRoutes.staffPickup,
      routes: [
        GoRoute(
          path: AppRoutes.staffPickup,
          builder: (_, _) => const PickupScanPage(),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          staffRepositoryProvider.overrideWithValue(staff),
          storeRepositoryProvider.overrideWithValue(_MockStoreRepository()),
          fakeCamera('r1'),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Abre primero el panel de tienda para escanear.'),
      findsOneWidget,
    );
    expect(find.text('simular lectura'), findsNothing);
  });

  testWidgets('the short code can be typed when the camera fails', (
    tester,
  ) async {
    desk([reservation('6b0db8d1288ca6a8725c1a2b')]);
    when(() => staff.deliver('6b0db8d1288ca6a8725c1a2b')).thenAnswer(
      (_) async =>
          reservation('6b0db8d1288ca6a8725c1a2b', status: const Delivered()),
    );
    await openScanner(tester);

    await tester.enterText(find.byType(TextField), 'bk-1a2b');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Marcar entregada'));
    await tester.pumpAndSettle();

    verify(() => staff.deliver('6b0db8d1288ca6a8725c1a2b')).called(1);
  });

  testWidgets('a reservation made after opening the panel is found', (
    tester,
  ) async {
    desk([]);
    await openScanner(tester, code: 'r9');
    desk([reservation('r9')]);

    await scan(tester);

    verify(() => staff.listReservations()).called(2);
    expect(find.text('Entregar reserva'), findsOneWidget);
  });
}
