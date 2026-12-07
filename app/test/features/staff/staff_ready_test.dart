import 'package:bookia_mobile/features/reservations/domain/entities/reservation.dart';
import 'package:bookia_mobile/features/reservations/domain/entities/reservation_status.dart';
import 'package:bookia_mobile/features/staff/domain/entities/staff_profile.dart';
import 'package:bookia_mobile/features/staff/domain/repositories/staff_repository.dart';
import 'package:bookia_mobile/features/staff/presentation/pages/staff_panel_page.dart';
import 'package:bookia_mobile/features/staff/presentation/providers.dart';
import 'package:bookia_mobile/features/stores/domain/entities/store.dart';
import 'package:bookia_mobile/features/stores/domain/repositories/store_repository.dart';
import 'package:bookia_mobile/features/stores/presentation/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _MockStaffRepository extends Mock implements StaffRepository {}

class _MockStoreRepository extends Mock implements StoreRepository {}

const _owner = StaffProfile(
  name: 'Encargado Azalea',
  role: 'store_owner',
  storeId: 's1',
  mustChangePassword: false,
);

Reservation _reservation(
  String id, {
  ReservationStatus status = const Confirmed(),
  int day = 30,
  String reader = 'Ana López',
  String store = 'Librería Azalea',
}) => Reservation(
  id: id,
  offerId: 'o-$id',
  price: 75,
  quantity: 1,
  status: status,
  expiresAt: DateTime.utc(2026, 11, day),
  createdAt: DateTime.now(),
  book: ReservationBook(id: 'b-$id', title: 'Libro $id', author: 'Autor'),
  store: ReservationStore(id: 's-$id', name: store),
  reader: ReservationReader(name: reader, email: '$id@bookia.mx'),
);

void main() {
  late _MockStaffRepository staff;
  late _MockStoreRepository stores;
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    staff = _MockStaffRepository();
    stores = _MockStoreRepository();
    when(() => staff.getProfile()).thenAnswer((_) async => _owner);
    when(() => stores.getStore('s1')).thenAnswer(
      (_) async => const StoreDetail(
        store: Store(id: 's1', name: 'Librería Azalea', address: 'Calle'),
        offers: [],
      ),
    );
  });

  void desk(List<Reservation> list) =>
      when(() => staff.listReservations()).thenAnswer((_) async => list);

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      routes: [GoRoute(path: '/', builder: (_, _) => const StaffPanelPage())],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          staffRepositoryProvider.overrideWithValue(staff),
          storeRepositoryProvider.overrideWithValue(stores),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('lists confirmed reservations with the reader to hand over', (
    tester,
  ) async {
    desk([
      _reservation('late', day: 30),
      _reservation('soon', day: 28, reader: 'Luis'),
      _reservation('p1', status: const Pending()),
    ]);
    await pump(tester);

    expect(find.text('Por entregar (2)'), findsOneWidget);
    expect(find.text('Ana López'), findsNWidgets(2));
    expect(find.text('Luis'), findsOneWidget);
    // The one that expires first goes on top.
    final soon = tester.getTopLeft(find.text('Libro soon')).dy;
    final late = tester.getTopLeft(find.text('Libro late')).dy;
    expect(soon, lessThan(late));
  });

  testWidgets('Entregar marks the reservation delivered', (tester) async {
    desk([_reservation('r1')]);
    when(() => staff.deliver('r1'))
        .thenAnswer((_) async => _reservation('r1', status: const Delivered()));
    await pump(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'Entregar'));
    await tester.pumpAndSettle();

    verify(() => staff.deliver('r1')).called(1);
    expect(find.text('Por entregar (0)'), findsOneWidget);
    expect(find.text('No hay apartados listos para entregar.'), findsOneWidget);
  });

  testWidgets('cancelling a confirmed reservation asks first', (tester) async {
    desk([_reservation('r1')]);
    when(() => staff.reject('r1'))
        .thenAnswer((_) async => _reservation('r1', status: const Cancelled()));
    await pump(tester);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('Cancelar reserva'), findsOneWidget);
    await tester.tap(find.text('No'));
    await tester.pumpAndSettle();
    verifyNever(() => staff.reject('r1'));

    await tester.tap(find.widgetWithText(OutlinedButton, 'Cancelar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sí, cancelar'));
    await tester.pumpAndSettle();
    verify(() => staff.reject('r1')).called(1);
    expect(find.text('Por entregar (0)'), findsOneWidget);
  });

  testWidgets('the admin sees which store each reservation is from', (
    tester,
  ) async {
    when(() => staff.getProfile()).thenAnswer(
      (_) async => const StaffProfile(
        name: '',
        email: 'admin@bookia.local',
        role: 'admin',
        mustChangePassword: false,
      ),
    );
    desk([_reservation('r1', store: 'Papelería Necaxa')]);
    await pump(tester);

    expect(find.text('Administración'), findsOneWidget);
    expect(find.text('Hola, admin@bookia.local'), findsOneWidget);
    expect(find.text('Ana López · Papelería Necaxa'), findsOneWidget);
  });

  testWidgets('pulling down reads the desk again', (tester) async {
    desk([]);
    await pump(tester);
    desk([_reservation('new')]);

    await tester
        .widget<RefreshIndicator>(find.byType(RefreshIndicator))
        .onRefresh();
    await tester.pumpAndSettle();

    verify(() => staff.listReservations()).called(2);
    expect(find.text('Libro new'), findsOneWidget);
  });
}
