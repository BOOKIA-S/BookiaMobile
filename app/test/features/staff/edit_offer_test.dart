import 'dart:async';

import 'package:bookia_mobile/app/router.dart';
import 'package:bookia_mobile/core/error/failure.dart';
import 'package:bookia_mobile/features/reservations/domain/entities/reservation.dart';
import 'package:bookia_mobile/features/reservations/domain/entities/reservation_status.dart';
import 'package:bookia_mobile/features/staff/domain/entities/staff_profile.dart';
import 'package:bookia_mobile/features/staff/domain/repositories/staff_repository.dart';
import 'package:bookia_mobile/features/staff/presentation/pages/edit_offer_page.dart';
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
  name: 'Karol',
  role: 'store_owner',
  storeId: 's1',
  mustChangePassword: false,
);

StoreOffer offer(String id, {int stock = 6, double price = 75}) => StoreOffer(
  id: id,
  bookId: 'b-$id',
  title: 'Libro $id',
  author: 'Autor $id',
  price: price,
  stock: stock,
  isAvailable: stock > 0,
);

Reservation held(String offerId, int quantity, {String id = 'r'}) =>
    Reservation(
      id: '$id-$offerId',
      offerId: offerId,
      price: 75,
      quantity: quantity,
      status: const Pending(),
      expiresAt: DateTime.utc(2026, 11, 30),
    );

void main() {
  late _MockStaffRepository staff;
  late _MockStoreRepository stores;

  setUpAll(() => registerFallbackValue(offer('fallback')));
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    staff = _MockStaffRepository();
    stores = _MockStoreRepository();
    when(() => staff.getProfile()).thenAnswer((_) async => _owner);
    when(() => staff.listReservations()).thenAnswer((_) async => const []);
    when(() => stores.getStore('s1')).thenAnswer(
      (_) async => StoreDetail(
        store: const Store(id: 's1', name: 'Librería Azalea', address: 'Calle'),
        offers: [offer('a'), offer('b', stock: 2), offer('c', stock: 0)],
      ),
    );
  });

  /// Shows the panel; with [open] it then pushes the editor of that offer,
  /// the way the catalog does.
  Future<void> pump(WidgetTester tester, {String? open}) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const StaffPanelPage()),
        GoRoute(
          path: AppRoutes.staffOfferPattern,
          builder: (_, state) =>
              EditOfferPage(offerId: state.pathParameters['id']!),
        ),
      ],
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
    if (open != null) {
      unawaited(router.push<void>(AppRoutes.staffOffer(open)));
      await tester.pumpAndSettle();
    }
  }

  void answerSave() =>
      when(
        () => staff.updateOffer(
          any(),
          price: any(named: 'price'),
          stock: any(named: 'stock'),
        ),
      ).thenAnswer(
        (call) async => (call.positionalArguments.first as StoreOffer).copyWith(
          price: call.namedArguments[#price] as double,
          stock: call.namedArguments[#stock] as int,
        ),
      );

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  String textOf(WidgetTester tester, String label) =>
      tester.widget<TextFormField>(field(label)).controller!.text;

  group('EditOfferPage', () {
    testWidgets('saves the new price and stock and goes back', (tester) async {
      answerSave();
      await pump(tester, open: 'a');

      await tester.enterText(field('Precio (MXN)'), '80,5');
      await tester.tap(find.byTooltip('Una más'));
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      verify(() => staff.updateOffer(any(), price: 80.5, stock: 7)).called(1);
      expect(find.text('Oferta actualizada.'), findsOneWidget);
      expect(find.text('Panel de tienda'), findsOneWidget);
      expect(find.text('Editar oferta'), findsNothing);
    });

    testWidgets('the saved values show on the catalog', (tester) async {
      answerSave();
      await pump(tester);
      await tester.scrollUntilVisible(find.text('Libro a'), 200);
      await tester.ensureVisible(find.text('Libro a'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Libro a'));
      await tester.pumpAndSettle();

      await tester.enterText(field('Precio (MXN)'), '90');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      expect(find.text('Panel de tienda'), findsOneWidget);
      expect(find.text('Autor a · \$90.00'), findsOneWidget);
    });

    testWidgets('the buttons move the stock and it never goes below 0', (
      tester,
    ) async {
      await pump(tester, open: 'c');

      await tester.tap(find.byTooltip('Una menos'));
      expect(textOf(tester, 'Existencias'), '0');
      await tester.tap(find.byTooltip('Una más'));
      await tester.tap(find.byTooltip('Una más'));
      expect(textOf(tester, 'Existencias'), '2');
      await tester.tap(find.byTooltip('Una menos'));
      expect(textOf(tester, 'Existencias'), '1');
    });

    testWidgets('an empty price or stock is not sent', (tester) async {
      await pump(tester, open: 'a');

      await tester.enterText(field('Precio (MXN)'), '');
      await tester.enterText(field('Existencias'), '');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      expect(find.text('Escribe un precio de 0 o más.'), findsOneWidget);
      expect(find.text('Escribe las existencias (0 o más).'), findsOneWidget);
      verifyNever(
        () => staff.updateOffer(
          any(),
          price: any(named: 'price'),
          stock: any(named: 'stock'),
        ),
      );
    });

    testWidgets('shows how many copies are held by reservations', (
      tester,
    ) async {
      when(() => staff.listReservations()).thenAnswer(
        (_) async => [held('a', 2), held('a', 1, id: 'x'), held('b', 1)],
      );

      await pump(tester, open: 'a');
      expect(find.text('3 apartadas en reservas'), findsOneWidget);

      await pump(tester, open: 'b');
      expect(find.text('1 apartada en reservas'), findsOneWidget);

      await pump(tester, open: 'c');
      expect(find.textContaining('apartada'), findsNothing);
    });

    testWidgets('a refusal of the API is shown and the form stays', (
      tester,
    ) async {
      when(
        () => staff.updateOffer(
          any(),
          price: any(named: 'price'),
          stock: any(named: 'stock'),
        ),
      ).thenAnswer(
        (_) => Future.error(const ForbiddenFailure('No es de tu tienda.')),
      );
      await pump(tester, open: 'a');

      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      expect(find.text('No es de tu tienda.'), findsOneWidget);
      expect(find.text('Editar oferta'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Guardar'))
            .onPressed,
        isNotNull,
      );
    });

    testWidgets('an offer that is not in the catalog says so', (tester) async {
      await pump(tester, open: 'zzz');

      expect(find.text('Esta oferta ya no está disponible.'), findsOneWidget);
      expect(find.text('Guardar'), findsNothing);
    });
  });
}
